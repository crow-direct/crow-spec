// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

import {IHoldbackBeacon} from "./IHoldbackBeacon.sol";

/// @title The Holdback settlement program, EVM binding, conformance level L2
/// @notice Holds a buyer's funds against work a seller delivers, and pays them out by the terms both signed
///         (`protocol.md` v0.20007). It meets L0 (settle without an adjudicator), L1 (named adjudicators judge) and
///         L2 (a grace period after a reject, and seller retries).
/// @dev Every description of the implementation lives in this file; `HoldbackSettlement.sol` carries none.
///      - **No owner.** The contract has no owner, role, pause, upgrade path, fallback or receive function. A new
///        version is a new deployment, which parties choose by signing under its domain.
///      - **Domain.** EIP-712 domain `{name: "Holdback", version: "0.2", chainId, verifyingContract: this}`.
///      - **Custody.** The contract holds the settlement token itself. One token per deployment, fixed at deploy.
///      - **Stateless terms.** Nothing is stored before funding. Every call carries the terms, and the contract
///        recomputes the commitment ID from them, so only one small record per deal is stored.
///      - **Anyone submits.** Every function can be called by anyone; signatures, not the caller, carry authority.
///      - **Signatures.** ECDSA for an address without code and ERC-1271 for a contract, through Solady's
///        `SignatureCheckerLib`.
///      - **Field names.** Every struct field and every EIP-712 type string uses `protocol.md` section 13's names.
///      - **Events.** One event per state change, as `protocol.md` 6.10 lists, with the commitment ID as the first
///        indexed topic. Folding a deal's events with its terms gives its stage, payments and released key.
///      - **Steps compose.** No function reads the caller, so any multicall contract can bundle steps into one
///        transaction, such as a delivery and its decision, or funding and a delivery.
///      - **Enums in typed data.** The role, outcome and default outcome are `uint8` codes, listed below.
///      - **Ends of a deal**, as bits of `Fee.paidAt`: 1 accept, 2 reject, 4 buyer's accept before any decision,
///        8 reclaim, 16 default outcome, 32 waiver.
interface IHoldbackSettlement {
    /// @notice Where a deal stands.
    /// @dev `None`: not funded. `Held`: funded, waiting for a delivery. `Delivered`: waiting for the primary
    ///      adjudicator, the buyer, or a timeout. `FallbackJudging`: the fallback adjudicator's turn. `Escalated`: the
    ///      appeal adjudicator's turn. `Rejected`: a reject holds the price for the grace period. `Released`, `Refunded`,
    ///      `Settled` and `Varied` are final; `Varied` means the hold moved to new terms.
    enum Stage {
        None,
        Held,
        Delivered,
        FallbackJudging,
        Escalated,
        Rejected,
        Released,
        Refunded,
        Settled,
        Varied
    }

    /// @notice A fee beside the price (`protocol.md` 7.5).
    /// @param recipient The account paid, never this contract. The zero address names the adjudicator's fee, whose rules are fixed: it is
    ///        paid once, to the adjudicator whose accept or reject settles it, and returns to the buyer at every other
    ///        end; its `paidAt` is ignored.
    /// @param amount Base units of the settlement token.
    /// @param paidAt The ends at which the fee is paid, as bits (see the contract description), at most 63. At every
    ///        other end it returns to the buyer's payment account.
    struct Fee {
        address recipient;
        uint256 amount;
        uint8 paidAt;
    }

    /// @notice An extension the terms carry (`protocol.md` 6.9).
    /// @param id The extension's identifier.
    /// @param critical Whether a party that does not implement it must refuse the deal. This deployment implements no
    ///        extension, so it refuses every critical one.
    /// @param bodyHash The hash of the extension's body.
    struct Extension {
        string id;
        bool critical;
        bytes32 bodyHash;
    }

    /// @notice The terms both parties sign (`protocol.md` 13). Their EIP-712 struct hash is the commitment ID.
    /// @param protocolVersion Must be "0.2".
    /// @param buyer The buyer's signing account.
    /// @param seller The seller's signing account, whose signature over the terms is the offer.
    /// @param buyerPayment Funds the hold and receives every refund. Not this contract.
    /// @param sellerPayout Receives every payment to the seller. Not this contract.
    /// @param deliverableHash Body hash of the work's description.
    /// @param acceptanceHash Body hash of the acceptance criteria.
    /// @param token Must be this deployment's token.
    /// @param price Base units held for the seller.
    /// @param primaryAdjudicator The primary adjudicator, or zero to decline adjudication.
    /// @param fallbackAdjudicator The fallback adjudicator, or zero. Must be zero when `primaryAdjudicator` is.
    /// @param appealAdjudicator The appeal adjudicator, or zero. Must be zero when `primaryAdjudicator` is.
    /// @param policyHash The primary's judging policy, which its acceptance must match.
    /// @param registryHash The judge registry the panels are drawn from, which its acceptance must match.
    /// @param fees Every fee beside the price.
    /// @param defaultOutcome Where the price goes when no decision comes in time: 0 the buyer, 1 the seller.
    /// @param offerExpiresAt Funding must happen before this time.
    /// @param fundBy Funding must also happen before this time.
    /// @param deliverBy The first delivery must happen before this time.
    /// @param judgeBy The primary's deadline for the first delivery.
    /// @param fallbackBy The fallback's deadline for the first delivery.
    /// @param appealDecideWindow Seconds the appeal adjudicator has from an escalation. Above zero, at most 2^32 - 1.
    /// @param rejectGraceWindow Seconds a reject holds the price. Zero refunds at once. At most 2^32 - 1.
    /// @param maxSubmissions Deliveries the seller may post, 1 or more. Above 1 needs a grace window above zero.
    /// @param buyerEncryptionKey The buyer's public key for its sealed copy of the content key.
    /// @param extensions Extensions, if any.
    /// @param nonce Unique per terms.
    /// @param createdAt When the terms were made.
    struct Terms {
        string protocolVersion;
        address buyer;
        address seller;
        address buyerPayment;
        address sellerPayout;
        bytes32 deliverableHash;
        bytes32 acceptanceHash;
        address token;
        uint256 price;
        address primaryAdjudicator;
        address fallbackAdjudicator;
        address appealAdjudicator;
        bytes32 policyHash;
        bytes32 registryHash;
        Fee[] fees;
        uint8 defaultOutcome;
        uint64 offerExpiresAt;
        uint64 fundBy;
        uint64 deliverBy;
        uint64 judgeBy;
        uint64 fallbackBy;
        uint64 appealDecideWindow;
        uint64 rejectGraceWindow;
        uint8 maxSubmissions;
        bytes buyerEncryptionKey;
        Extension[] extensions;
        bytes32 nonce;
        uint64 createdAt;
    }

    /// @notice The primary adjudicator's acceptance of a deal, signed before funding.
    /// @param commitmentId The deal.
    /// @param adjudicator Must be the terms' primary.
    /// @param seedCommitment The end of the primary's per-attempt seed chain: attempt k's seed, hashed k times with
    ///        keccak256, equals this value.
    /// @param policyHash Must equal the terms'.
    /// @param registryHash Must equal the terms'.
    /// @param fee Must equal the adjudicator's fee in the terms.
    /// @param nonce Unique per acceptance.
    /// @param expiresAt Funding must happen before this time.
    struct Acceptance {
        bytes32 commitmentId;
        address adjudicator;
        bytes32 seedCommitment;
        bytes32 policyHash;
        bytes32 registryHash;
        uint256 fee;
        bytes32 nonce;
        uint64 expiresAt;
    }

    /// @notice The buyer's agreement to the terms.
    /// @param commitmentId The deal.
    /// @param buyer Must be the terms' buyer.
    /// @param nonce Unique per agreement.
    /// @param expiresAt Funding must happen before this time.
    struct Agreement {
        bytes32 commitmentId;
        address buyer;
        bytes32 nonce;
        uint64 expiresAt;
    }

    /// @notice The buyer's payment account's ERC-3009 `ReceiveWithAuthorization` for the amount owed.
    /// @dev The authorization's `from` is the terms' `buyerPayment`, its `to` this contract, its nonce the commitment
    ///      ID, and its `value` the amount owed: the price plus every fee, or for a variation only the amount by which
    ///      the new hold exceeds the old. Ignored when nothing is owed.
    /// @param validAfter The authorization's start.
    /// @param validBefore The authorization's end.
    /// @param signature The payment account's signature, checked by the token.
    struct Funding {
        uint256 validAfter;
        uint256 validBefore;
        bytes signature;
    }

    /// @notice Everything funding needs, in one argument.
    /// @param terms The terms.
    /// @param sellerSignature The seller's signature over the terms.
    /// @param acceptance The primary's acceptance; ignored when the terms name no primary.
    /// @param acceptanceSignature The primary's signature; ignored when the terms name no primary.
    /// @param agreement The buyer's agreement.
    /// @param agreementSignature The buyer's signature.
    /// @param funding The payment account's authorization.
    struct Offer {
        Terms terms;
        bytes sellerSignature;
        Acceptance acceptance;
        bytes acceptanceSignature;
        Agreement agreement;
        bytes agreementSignature;
        Funding funding;
    }

    /// @notice The content key sealed to one adjudicator.
    /// @param recipient The adjudicator.
    /// @param scheme The sealing scheme, such as `x25519-xsalsa20poly1305`.
    /// @param ciphertext The sealed key.
    struct SealedKey {
        address recipient;
        string scheme;
        bytes ciphertext;
    }

    /// @notice The content key sealed to the buyer.
    /// @param scheme The sealing scheme.
    /// @param ciphertext The sealed key; its keccak256 is the delivery's `buyerSealedKeyHash`. May be empty when an
    ///        adjudicator will release the key and the default outcome refunds the buyer.
    struct BuyerKey {
        string scheme;
        bytes ciphertext;
    }

    /// @notice The seller's signed delivery. Its EIP-712 struct hash is the delivery hash.
    /// @param commitmentId The deal.
    /// @param attempt The previous attempt plus 1.
    /// @param ciphertextLocation Where the encrypted work is stored.
    /// @param ciphertextHash Content hash of the encrypted work.
    /// @param ciphertextSize Bytes of the encrypted work.
    /// @param cipher The authenticated-encryption cipher, such as `aes-256-gcm`.
    /// @param plaintextHash Content hash of the work.
    /// @param plaintextType The work's media type.
    /// @param hashFunction The content-hash function, such as `sha-256`.
    /// @param adjudicatorKeys The content key sealed to each named adjudicator.
    /// @param buyerSealedKeyHash keccak256 of the buyer's sealed key. Never zero.
    /// @param buyerSealedKey The buyer's sealed key itself. Required when the terms name no primary or their default
    ///        outcome pays the seller, so the contract can release it without an adjudicator.
    /// @param proofs Proofs of correct encryption, for adjudicators whose policy accepts them.
    /// @param submittedAt When the seller made the delivery.
    struct Delivery {
        bytes32 commitmentId;
        uint8 attempt;
        string ciphertextLocation;
        bytes32 ciphertextHash;
        uint64 ciphertextSize;
        string cipher;
        bytes32 plaintextHash;
        string plaintextType;
        string hashFunction;
        SealedKey[] adjudicatorKeys;
        bytes32 buyerSealedKeyHash;
        BuyerKey buyerSealedKey;
        bytes[] proofs;
        uint64 submittedAt;
    }

    /// @notice A beacon round, for the fallback's and the appeal adjudicator's seeds.
    /// @param round The round the contract expects (see `decide`).
    /// @param value The round's value, which must equal what the beacon returns for the proof.
    /// @param proof The beacon's proof.
    struct Beacon {
        uint64 round;
        bytes32 value;
        bytes proof;
    }

    /// @notice An adjudicator's signed decision.
    /// @param commitmentId The deal.
    /// @param attempt The current attempt.
    /// @param deliveryHash The current delivery's hash.
    /// @param adjudicator The adjudicator whose turn it is.
    /// @param role 0 primary, 1 fallback, 2 appeal.
    /// @param outcome 0 accept, 1 reject, 2 escalate. The appeal adjudicator cannot escalate, and nobody can escalate
    ///        when the terms name no appeal adjudicator.
    /// @param seed The panel seed. The primary's must hash, `attempt` times with keccak256, to its seed commitment.
    ///        The fallback's and the appeal adjudicator's must equal keccak256(abi.encode(commitmentId, role, attempt,
    ///        beacon value)).
    /// @param policyHash Must equal the terms'.
    /// @param registryHash Must equal the terms'.
    /// @param judgmentRecordHash The hash of the judgment record.
    /// @param buyerKey On accept only: the buyer's sealed key, whose keccak256 must equal the delivery's
    ///        `buyerSealedKeyHash`. Empty otherwise.
    /// @param escalationKeys On escalate only: the content key sealed to the appeal adjudicator. Empty otherwise.
    /// @param beacon The beacon round, for the fallback and the appeal adjudicator. Ignored for the primary.
    /// @param nonce Unique per decision.
    /// @param expiresAt The decision must be applied before this time.
    struct Decision {
        bytes32 commitmentId;
        uint8 attempt;
        bytes32 deliveryHash;
        address adjudicator;
        uint8 role;
        uint8 outcome;
        bytes32 seed;
        bytes32 policyHash;
        bytes32 registryHash;
        bytes32 judgmentRecordHash;
        bytes buyerKey;
        SealedKey[] escalationKeys;
        Beacon beacon;
        bytes32 nonce;
        uint64 expiresAt;
    }

    /// @notice The buyer's acceptance of a delivery, before any decision or during the grace period after a reject.
    /// @param commitmentId The deal.
    /// @param buyer Must be the terms' buyer.
    /// @param attempt The current attempt.
    /// @param deliveryHash The current delivery's hash.
    /// @param nonce Unique per acceptance.
    /// @param expiresAt Must be applied before this time.
    struct Accept {
        bytes32 commitmentId;
        address buyer;
        uint8 attempt;
        bytes32 deliveryHash;
        bytes32 nonce;
        uint64 expiresAt;
    }

    /// @notice One payment in a waiver.
    /// @param account The buyer's payment account or the seller's payout account.
    /// @param amount Base units.
    struct Payout {
        address account;
        uint256 amount;
    }

    /// @notice A waiver both parties sign: the price split as they agree (`protocol.md` 7.6).
    /// @param commitmentId The deal.
    /// @param deliveryHash The current delivery's hash, or zero before any delivery.
    /// @param payouts Payments to the two parties' accounts, summing to the price.
    /// @param releaseKey Whether the buyer receives the content key; needs a delivery.
    /// @param nonce Unique per settlement.
    /// @param expiresAt Must be applied before this time.
    struct Settlement {
        bytes32 commitmentId;
        bytes32 deliveryHash;
        Payout[] payouts;
        bool releaseKey;
        bytes32 nonce;
        uint64 expiresAt;
    }

    /// @notice A variation both parties sign: the deal's hold moves to new terms (`protocol.md` 7.6).
    /// @param commitmentId The deal varied, which must be in `Held`.
    /// @param nextCommitmentId The new terms' commitment ID.
    /// @param nonce Unique per variation.
    /// @param expiresAt Must be applied before this time.
    struct Variation {
        bytes32 commitmentId;
        bytes32 nextCommitmentId;
        bytes32 nonce;
        uint64 expiresAt;
    }

    /// @notice The record stored for each funded deal.
    /// @param stage Where the deal stands.
    /// @param attempt The number of deliveries posted.
    /// @param feesSettled Whether every fee has been paid or returned.
    /// @param clock The time the current window counts from: the latest delivery in `Delivered` and
    ///        `FallbackJudging`, the escalation in `Escalated`, the reject in `Rejected`.
    /// @param deliveryHash The latest delivery's hash.
    /// @param sealedKeyHash The latest delivery's `buyerSealedKeyHash`.
    /// @param seedCommitment The primary's seed commitment, or zero.
    struct Deal {
        Stage stage;
        uint8 attempt;
        bool feesSettled;
        uint64 clock;
        bytes32 deliveryHash;
        bytes32 sealedKeyHash;
        bytes32 seedCommitment;
    }

    /// @notice A deal was funded. `hold` is the new deal's whole hold; after a variation only the difference was
    ///         pulled, which `Varied` lets a reader reconcile.
    event Funded(bytes32 indexed commitmentId, address indexed buyer, address indexed seller, uint256 hold);
    /// @notice A delivery was posted.
    event Delivered(bytes32 indexed commitmentId, uint8 attempt, bytes32 deliveryHash);
    /// @notice An adjudicator's decision was applied.
    event Decided(
        bytes32 indexed commitmentId,
        address indexed adjudicator,
        uint8 role,
        uint8 outcome,
        bytes32 judgmentRecordHash,
        bytes32 seed
    );
    /// @notice The fallback adjudicator's turn began.
    event FallbackStarted(bytes32 indexed commitmentId);
    /// @notice The buyer accepted a delivery.
    event Accepted(bytes32 indexed commitmentId, uint8 attempt);
    /// @notice The content key was released to the buyer.
    event KeyReleased(bytes32 indexed commitmentId, bytes buyerKey);
    /// @notice Tokens left the hold.
    event Paid(bytes32 indexed commitmentId, address indexed to, uint256 amount);
    /// @notice A deal's hold moved to new terms.
    event Varied(bytes32 indexed commitmentId, bytes32 indexed nextCommitmentId);
    /// @notice A deal reached a final stage.
    event Closed(bytes32 indexed commitmentId, Stage stage);

    /// @notice The deal is not at a stage this step accepts.
    error WrongStage(Stage stage);
    /// @notice A deadline for this step has passed.
    error TooLate();
    /// @notice A timeout was triggered before its deadline.
    error TooEarly();
    /// @notice A message has expired.
    error Expired();
    /// @notice A signature does not verify for its signer.
    error BadSignature();
    /// @notice The terms are malformed or self-contradictory, or need something this deployment does not run.
    error BadTerms();
    /// @notice A message names another deal, delivery, attempt, adjudicator, role or hash.
    error BadMessage();
    /// @notice A seed does not match its commitment or its beacon round.
    error BadSeed();
    /// @notice A key does not match the delivery's commitment.
    error BadKey();
    /// @notice A constructor argument is zero, or the beacon margin is zero outside a local chain (chain ID 31337, where
    ///         tests run with a beacon that needs no margin).
    error ZeroArgument();

    /// @notice Agrees to the terms and funds the hold, in one step.
    /// @dev Checks every term rule, the seller's, the primary's (if named) and the buyer's signatures, then pulls the
    ///      price plus every fee from the buyer's payment account through ERC-3009.
    /// @param offer The terms, the signatures and the funding authorization.
    /// @return commitmentId The deal's ID.
    function agreeAndFund(Offer calldata offer) external returns (bytes32 commitmentId);

    /// @notice Posts the seller's delivery: the first before `deliverBy`, or a retry during the grace period after a
    ///         reject, while attempts remain.
    /// @param terms The terms.
    /// @param delivery The delivery.
    /// @param sellerSignature The seller's signature over the delivery.
    function deliver(Terms calldata terms, Delivery calldata delivery, bytes calldata sellerSignature) external;

    /// @notice Applies the decision of the adjudicator whose turn it is.
    /// @dev The primary decides in `Delivered`, before the judging deadline. The fallback decides in
    ///      `FallbackJudging`, before the fallback deadline. The appeal adjudicator decides in `Escalated`, within
    ///      `appealDecideWindow`. For the first attempt the deadlines are `judgeBy` and `fallbackBy`; for a retry they
    ///      are the same lengths counted from the retry's time. The fallback's beacon round is `roundAt(judging
    ///      deadline + beacon margin)`, and the appeal adjudicator's `roundAt(escalation time + beacon margin)`.
    ///      An accept pays the price to the seller and releases the key. A reject pays the adjudicator's fee, and holds
    ///      the price for the grace window, or refunds it at once when the window is zero. An escalation moves no money.
    ///      Every other fee is paid or returned at the first accept or reject.
    /// @param terms The terms.
    /// @param decision The decision.
    /// @param signature The adjudicator's signature over the decision.
    function decide(Terms calldata terms, Decision calldata decision, bytes calldata signature) external;

    /// @notice Applies the buyer's acceptance before any decision (`Delivered` or `FallbackJudging`), or in `Rejected`
    ///         before the grace window ends. Pays the price to the seller and releases the key.
    /// @dev An acceptance names one delivery and is limited only by its own `expiresAt`: one the buyer signed before a
    ///      reject can still be applied during the grace window that follows.
    /// @param terms The terms.
    /// @param acceptance The acceptance.
    /// @param buyerSignature The buyer's signature over the acceptance.
    /// @param buyerKey The buyer's sealed key, matching the delivery's commitment.
    function accept(
        Terms calldata terms,
        Accept calldata acceptance,
        bytes calldata buyerSignature,
        bytes calldata buyerKey
    ) external;

    /// @notice Applies a waiver both parties signed, at any stage before the deal is final; in `Rejected`, before the
    ///         grace window ends.
    /// @param terms The terms.
    /// @param settlement The waiver.
    /// @param buyerSignature The buyer's signature over the waiver.
    /// @param sellerSignature The seller's signature over the same waiver.
    /// @param buyerKey The buyer's sealed key when the waiver releases it; empty otherwise.
    function settle(
        Terms calldata terms,
        Settlement calldata settlement,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        bytes calldata buyerKey
    ) external;

    /// @notice Applies a waiver both parties signed that names late work: a delivery the seller signed but did not post.
    /// @dev Only in `Held`. Checks the seller's signature over the delivery, records it as attempt 1, then applies the
    ///      waiver as `settle` does; a released key must be the one that delivery committed. A reclaim may race it after
    ///      `deliverBy`, and the first step applied wins.
    ///      A call that loses the race still reveals its `buyerKey` in public calldata, so the buyer could open the work
    ///      after a refund. Submit a waiver that releases the key through a private relay.
    /// @param terms The terms.
    /// @param settlement The waiver, whose `deliveryHash` is the late delivery's hash.
    /// @param buyerSignature The buyer's signature over the waiver.
    /// @param sellerSignature The seller's signature over the same waiver.
    /// @param delivery The late delivery.
    /// @param deliverySignature The seller's signature over the delivery.
    /// @param buyerKey The buyer's sealed key when the waiver releases it; empty otherwise.
    function settleLate(
        Terms calldata terms,
        Settlement calldata settlement,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        Delivery calldata delivery,
        bytes calldata deliverySignature,
        bytes calldata buyerKey
    ) external;

    /// @notice Varies a deal: moves its hold to new terms between the same buyer and seller, with the same payment
    ///         account, without the money leaving the contract.
    /// @dev Only in `Held`, before any delivery. The old deal closes as `Varied` and pays no fee. The new deal is
    ///      funded as `agreeAndFund` funds it, except that only the amount by which its hold exceeds the old hold is
    ///      pulled, and a smaller hold returns the difference to the buyer's payment account.
    /// @param terms The old terms.
    /// @param variation The variation both parties signed.
    /// @param buyerSignature The buyer's signature over the variation.
    /// @param sellerSignature The seller's signature over the variation.
    /// @param next The new deal's offer.
    /// @return commitmentId The new deal's ID.
    function vary(
        Terms calldata terms,
        Variation calldata variation,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        Offer calldata next
    ) external returns (bytes32 commitmentId);

    /// @notice Replaces a deal: applies a waiver of the old deal and funds new terms between the same buyer and
    ///         seller, in one transaction. Either both happen or neither does.
    /// @param terms The old terms.
    /// @param settlement The waiver of the old deal; it may not release the key.
    /// @param buyerSignature The buyer's signature over the waiver.
    /// @param sellerSignature The seller's signature over the waiver.
    /// @param next The new deal's offer, funded as `agreeAndFund` funds it.
    /// @return commitmentId The new deal's ID.
    function replace(
        Terms calldata terms,
        Settlement calldata settlement,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        Offer calldata next
    ) external returns (bytes32 commitmentId);

    /// @notice Refunds a deal with no delivery once `deliverBy` has passed.
    /// @param terms The terms.
    function reclaim(Terms calldata terms) external;

    /// @notice Starts the fallback adjudicator's turn once the primary's judging deadline has passed.
    /// @dev Reverts with `BadTerms` when the terms name no fallback; `triggerDefault` applies then.
    /// @param terms The terms, which must name a fallback.
    function triggerFallback(Terms calldata terms) external;

    /// @notice Applies the default outcome: in `Delivered` after the judging deadline when no fallback is named (or no
    ///         adjudicator at all), in `FallbackJudging` after the fallback deadline, or in `Escalated` after the
    ///         appeal window.
    /// @param terms The terms.
    /// @param buyerKey The buyer's sealed key when the default pays the seller; empty otherwise. It is public in the
    ///        delivery, so anyone can supply it.
    function triggerDefault(Terms calldata terms, bytes calldata buyerKey) external;

    /// @notice Refunds the price once a reject's grace window has passed.
    /// @param terms The terms.
    function refundAfterGrace(Terms calldata terms) external;

    /// @notice The stored record of a deal.
    function dealOf(bytes32 commitmentId) external view returns (Deal memory);

    /// @notice The commitment ID of a set of terms: their EIP-712 struct hash.
    function commitmentIdOf(Terms calldata terms) external pure returns (bytes32);

    /// @notice The delivery hash: the delivery's EIP-712 struct hash.
    function deliveryHashOf(Delivery calldata delivery) external pure returns (bytes32);

    /// @notice The EIP-712 digest a signer signs for a struct hash under this deployment's domain.
    function digestOf(bytes32 structHash) external view returns (bytes32);

    /// @notice The settlement token.
    function TOKEN() external view returns (address);

    /// @notice The beacon for fallback and appeal seeds.
    function BEACON() external view returns (IHoldbackBeacon);

    /// @notice Seconds added to a deadline before its beacon round, so no one can choose after seeing the round.
    function BEACON_MARGIN() external view returns (uint64);
}
