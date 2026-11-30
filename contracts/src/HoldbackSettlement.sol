// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

import {EIP712} from "solady/utils/EIP712.sol";
import {SignatureCheckerLib} from "solady/utils/SignatureCheckerLib.sol";
import {SafeTransferLib} from "solady/utils/SafeTransferLib.sol";
import {IHoldbackSettlement} from "./IHoldbackSettlement.sol";
import {IHoldbackBeacon} from "./IHoldbackBeacon.sol";

interface IERC3009 {
    function receiveWithAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        bytes memory signature
    ) external;
}

contract HoldbackSettlement is IHoldbackSettlement, EIP712 {
    uint8 internal constant PRIMARY = 0;
    uint8 internal constant FALLBACK = 1;
    uint8 internal constant APPEAL = 2;
    uint8 internal constant ACCEPT = 0;
    uint8 internal constant REJECT = 1;
    uint8 internal constant ESCALATE = 2;
    uint8 internal constant TO_SELLER = 1;
    uint8 internal constant END_ACCEPT = 1;
    uint8 internal constant END_REJECT = 2;
    uint8 internal constant END_BUYER_ACCEPT = 4;
    uint8 internal constant END_RECLAIM = 8;
    uint8 internal constant END_DEFAULT = 16;
    uint8 internal constant END_WAIVER = 32;

    string internal constant FEE_T = "Fee(address recipient,uint256 amount,uint8 paidAt)";
    string internal constant EXTENSION_T = "Extension(string id,bool critical,bytes32 bodyHash)";
    string internal constant SEALED_KEY_T = "SealedKey(address recipient,string scheme,bytes ciphertext)";
    string internal constant BUYER_KEY_T = "BuyerKey(string scheme,bytes ciphertext)";
    string internal constant BEACON_T = "Beacon(uint64 round,bytes32 value,bytes proof)";
    string internal constant PAYOUT_T = "Payout(address account,uint256 amount)";

    bytes32 internal constant FEE_TYPEHASH = keccak256(bytes(FEE_T));
    bytes32 internal constant EXTENSION_TYPEHASH = keccak256(bytes(EXTENSION_T));
    bytes32 internal constant SEALED_KEY_TYPEHASH = keccak256(bytes(SEALED_KEY_T));
    bytes32 internal constant BUYER_KEY_TYPEHASH = keccak256(bytes(BUYER_KEY_T));
    bytes32 internal constant BEACON_TYPEHASH = keccak256(bytes(BEACON_T));
    bytes32 internal constant PAYOUT_TYPEHASH = keccak256(bytes(PAYOUT_T));
    bytes32 internal constant TERMS_TYPEHASH = keccak256(
        abi.encodePacked(
            "Terms(string protocolVersion,address buyer,address seller,address buyerPayment,address sellerPayout,",
            "bytes32 deliverableHash,bytes32 acceptanceHash,address token,uint256 price,address primaryAdjudicator,",
            "address fallbackAdjudicator,address appealAdjudicator,bytes32 policyHash,bytes32 registryHash,Fee[] fees,",
            "uint8 defaultOutcome,uint64 offerExpiresAt,uint64 fundBy,uint64 deliverBy,uint64 judgeBy,uint64 fallbackBy,",
            "uint64 appealDecideWindow,uint64 rejectGraceWindow,uint8 maxSubmissions,bytes buyerEncryptionKey,",
            "Extension[] extensions,bytes32 nonce,uint64 createdAt)",
            EXTENSION_T,
            FEE_T
        )
    );
    bytes32 internal constant ACCEPTANCE_TYPEHASH = keccak256(
        "Acceptance(bytes32 commitmentId,address adjudicator,bytes32 seedCommitment,bytes32 policyHash,bytes32 registryHash,uint256 fee,bytes32 nonce,uint64 expiresAt)"
    );
    bytes32 internal constant AGREEMENT_TYPEHASH =
        keccak256("Agreement(bytes32 commitmentId,address buyer,bytes32 nonce,uint64 expiresAt)");
    bytes32 internal constant DELIVERY_TYPEHASH = keccak256(
        abi.encodePacked(
            "Delivery(bytes32 commitmentId,uint8 attempt,string ciphertextLocation,bytes32 ciphertextHash,",
            "uint64 ciphertextSize,string cipher,bytes32 plaintextHash,string plaintextType,string hashFunction,",
            "SealedKey[] adjudicatorKeys,bytes32 buyerSealedKeyHash,BuyerKey buyerSealedKey,bytes[] proofs,",
            "uint64 submittedAt)",
            BUYER_KEY_T,
            SEALED_KEY_T
        )
    );
    bytes32 internal constant DECISION_TYPEHASH = keccak256(
        abi.encodePacked(
            "Decision(bytes32 commitmentId,uint8 attempt,bytes32 deliveryHash,address adjudicator,uint8 role,",
            "uint8 outcome,bytes32 seed,bytes32 policyHash,bytes32 registryHash,bytes32 judgmentRecordHash,",
            "bytes buyerKey,SealedKey[] escalationKeys,Beacon beacon,bytes32 nonce,uint64 expiresAt)",
            BEACON_T,
            SEALED_KEY_T
        )
    );
    bytes32 internal constant ACCEPT_TYPEHASH = keccak256(
        "Accept(bytes32 commitmentId,address buyer,uint8 attempt,bytes32 deliveryHash,bytes32 nonce,uint64 expiresAt)"
    );
    bytes32 internal constant SETTLEMENT_TYPEHASH = keccak256(
        abi.encodePacked(
            "Settlement(bytes32 commitmentId,bytes32 deliveryHash,Payout[] payouts,bool releaseKey,bytes32 nonce,uint64 expiresAt)",
            PAYOUT_T
        )
    );
    bytes32 internal constant VARIATION_TYPEHASH =
        keccak256("Variation(bytes32 commitmentId,bytes32 nextCommitmentId,bytes32 nonce,uint64 expiresAt)");
    bytes32 internal constant VERSION_HASH = keccak256("0.2");

    address public immutable TOKEN;
    IHoldbackBeacon public immutable BEACON;
    uint64 public immutable BEACON_MARGIN;

    mapping(bytes32 => Deal) internal _deals;

    constructor(address token, IHoldbackBeacon beacon, uint64 beaconMargin) {
        if (token == address(0) || address(beacon) == address(0)) revert ZeroArgument();
        if (beaconMargin == 0 && block.chainid != 31337) revert ZeroArgument();
        TOKEN = token;
        BEACON = beacon;
        BEACON_MARGIN = beaconMargin;
    }

    function agreeAndFund(Offer calldata offer) external returns (bytes32) {
        return _agreeAndFund(offer, 0);
    }

    function deliver(Terms calldata t, Delivery calldata dv, bytes calldata sellerSignature) external {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (d.stage == Stage.Held) {
            if (block.timestamp >= t.deliverBy) revert TooLate();
        } else if (d.stage == Stage.Rejected) {
            if (d.attempt >= t.maxSubmissions) revert WrongStage(d.stage);
            if (block.timestamp >= uint256(d.clock) + t.rejectGraceWindow) revert TooLate();
        } else {
            revert WrongStage(d.stage);
        }
        if (dv.commitmentId != id || dv.attempt != d.attempt + 1 || dv.buyerSealedKeyHash == bytes32(0)) {
            revert BadMessage();
        }
        if (
            (t.primaryAdjudicator == address(0) || t.defaultOutcome == TO_SELLER)
                && keccak256(dv.buyerSealedKey.ciphertext) != dv.buyerSealedKeyHash
        ) revert BadKey();
        bytes32 deliveryHash = _hashDelivery(dv);
        _requireSigned(t.seller, deliveryHash, sellerSignature);
        d.stage = Stage.Delivered;
        d.attempt = dv.attempt;
        d.clock = uint64(block.timestamp);
        d.deliveryHash = deliveryHash;
        d.sealedKeyHash = dv.buyerSealedKeyHash;
        emit Delivered(id, dv.attempt, deliveryHash);
    }

    function decide(Terms calldata t, Decision calldata m, bytes calldata signature) external {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (
            m.commitmentId != id || m.attempt != d.attempt || m.deliveryHash != d.deliveryHash
                || m.policyHash != t.policyHash || m.registryHash != t.registryHash || m.outcome > ESCALATE
        ) revert BadMessage();
        if (block.timestamp >= m.expiresAt) revert Expired();
        address adjudicator;
        uint256 deadline;
        uint256 roundBase;
        if (d.stage == Stage.Delivered) {
            adjudicator = t.primaryAdjudicator;
            deadline = _judgeDeadline(t, d);
            if (m.role != PRIMARY) revert BadMessage();
        } else if (d.stage == Stage.FallbackJudging) {
            adjudicator = t.fallbackAdjudicator;
            deadline = _fallbackDeadline(t, d);
            roundBase = _judgeDeadline(t, d);
            if (m.role != FALLBACK) revert BadMessage();
        } else if (d.stage == Stage.Escalated) {
            adjudicator = t.appealAdjudicator;
            deadline = uint256(d.clock) + t.appealDecideWindow;
            roundBase = d.clock;
            if (m.role != APPEAL || m.outcome == ESCALATE) revert BadMessage();
        } else {
            revert WrongStage(d.stage);
        }
        if (adjudicator == address(0) || m.adjudicator != adjudicator) revert BadMessage();
        if (block.timestamp >= deadline) revert TooLate();
        if (m.outcome == ESCALATE && t.appealAdjudicator == address(0)) revert BadMessage();
        if ((m.outcome == ESCALATE) != (m.escalationKeys.length > 0)) revert BadMessage();
        if (m.role == PRIMARY) {
            bytes32 x = m.seed;
            for (uint256 i; i < m.attempt; ++i) {
                x = keccak256(abi.encodePacked(x));
            }
            if (x != d.seedCommitment) revert BadSeed();
        } else {
            if (m.beacon.round != BEACON.roundAt(roundBase + BEACON_MARGIN)) revert BadSeed();
            if (BEACON.beaconValue(m.beacon.round, m.beacon.proof) != m.beacon.value) revert BadSeed();
            if (m.seed != keccak256(abi.encode(id, m.role, m.attempt, m.beacon.value))) revert BadSeed();
        }
        _requireSigned(adjudicator, _hashDecision(m), signature);
        emit Decided(id, adjudicator, m.role, m.outcome, m.judgmentRecordHash, m.seed);
        if (m.outcome == ACCEPT) {
            if (keccak256(m.buyerKey) != d.sealedKeyHash) revert BadKey();
            _settleFees(id, t, d, END_ACCEPT, adjudicator);
            _close(id, d, Stage.Released);
            _pay(id, t.sellerPayout, t.price);
            emit KeyReleased(id, m.buyerKey);
        } else {
            if (m.buyerKey.length != 0) revert BadKey();
            if (m.outcome == REJECT) {
                _settleFees(id, t, d, END_REJECT, adjudicator);
                if (t.rejectGraceWindow == 0) {
                    _close(id, d, Stage.Refunded);
                    _pay(id, t.buyerPayment, t.price);
                } else {
                    d.stage = Stage.Rejected;
                    d.clock = uint64(block.timestamp);
                }
            } else {
                d.stage = Stage.Escalated;
                d.clock = uint64(block.timestamp);
            }
        }
    }

    function accept(Terms calldata t, Accept calldata a, bytes calldata buyerSignature, bytes calldata buyerKey)
        external
    {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (d.stage == Stage.Rejected) {
            if (block.timestamp >= uint256(d.clock) + t.rejectGraceWindow) revert TooLate();
        } else if (d.stage != Stage.Delivered && d.stage != Stage.FallbackJudging) {
            revert WrongStage(d.stage);
        }
        if (a.commitmentId != id || a.buyer != t.buyer || a.attempt != d.attempt || a.deliveryHash != d.deliveryHash) {
            revert BadMessage();
        }
        if (block.timestamp >= a.expiresAt) revert Expired();
        if (keccak256(buyerKey) != d.sealedKeyHash) revert BadKey();
        _requireSigned(
            t.buyer,
            keccak256(abi.encode(ACCEPT_TYPEHASH, a.commitmentId, a.buyer, a.attempt, a.deliveryHash, a.nonce, a.expiresAt)),
            buyerSignature
        );
        emit Accepted(id, a.attempt);
        _settleFees(id, t, d, END_BUYER_ACCEPT, address(0));
        _close(id, d, Stage.Released);
        _pay(id, t.sellerPayout, t.price);
        emit KeyReleased(id, buyerKey);
    }

    function settle(
        Terms calldata t,
        Settlement calldata m,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        bytes calldata buyerKey
    ) external {
        _settle(t, m, buyerSignature, sellerSignature, buyerKey);
    }

    function replace(
        Terms calldata t,
        Settlement calldata m,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        Offer calldata next
    ) external returns (bytes32) {
        if (m.releaseKey || next.terms.buyer != t.buyer || next.terms.seller != t.seller) revert BadMessage();
        _settle(t, m, buyerSignature, sellerSignature, "");
        return _agreeAndFund(next, 0);
    }

    function settleLate(
        Terms calldata t,
        Settlement calldata m,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        Delivery calldata dv,
        bytes calldata deliverySignature,
        bytes calldata buyerKey
    ) external {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (d.stage != Stage.Held) revert WrongStage(d.stage);
        if (dv.commitmentId != id || dv.attempt != 1 || dv.buyerSealedKeyHash == bytes32(0)) revert BadMessage();
        bytes32 deliveryHash = _hashDelivery(dv);
        _requireSigned(t.seller, deliveryHash, deliverySignature);
        d.attempt = 1;
        d.deliveryHash = deliveryHash;
        d.sealedKeyHash = dv.buyerSealedKeyHash;
        emit Delivered(id, 1, deliveryHash);
        _settle(t, m, buyerSignature, sellerSignature, buyerKey);
    }

    function vary(
        Terms calldata t,
        Variation calldata v,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        Offer calldata next
    ) external returns (bytes32) {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (d.stage != Stage.Held) revert WrongStage(d.stage);
        Terms calldata n = next.terms;
        if (
            v.commitmentId != id || v.nextCommitmentId != _id(n) || n.buyer != t.buyer || n.seller != t.seller
                || n.buyerPayment != t.buyerPayment
        ) revert BadMessage();
        if (block.timestamp >= v.expiresAt) revert Expired();
        bytes32 h = keccak256(abi.encode(VARIATION_TYPEHASH, v.commitmentId, v.nextCommitmentId, v.nonce, v.expiresAt));
        _requireSigned(t.buyer, h, buyerSignature);
        _requireSigned(t.seller, h, sellerSignature);
        d.feesSettled = true;
        _close(id, d, Stage.Varied);
        emit Varied(id, v.nextCommitmentId);
        return _agreeAndFund(next, t.price + _feeTotal(t));
    }

    function reclaim(Terms calldata t) external {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (d.stage != Stage.Held) revert WrongStage(d.stage);
        if (block.timestamp < t.deliverBy) revert TooEarly();
        _settleFees(id, t, d, END_RECLAIM, address(0));
        _close(id, d, Stage.Refunded);
        _pay(id, t.buyerPayment, t.price);
    }

    function triggerFallback(Terms calldata t) external {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (t.fallbackAdjudicator == address(0)) revert BadTerms();
        if (d.stage != Stage.Delivered) revert WrongStage(d.stage);
        if (block.timestamp < _judgeDeadline(t, d)) revert TooEarly();
        d.stage = Stage.FallbackJudging;
        emit FallbackStarted(id);
    }

    function triggerDefault(Terms calldata t, bytes calldata buyerKey) external {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        uint256 due;
        if (d.stage == Stage.Delivered && t.fallbackAdjudicator == address(0)) {
            due = _judgeDeadline(t, d);
        } else if (d.stage == Stage.FallbackJudging) {
            due = _fallbackDeadline(t, d);
        } else if (d.stage == Stage.Escalated) {
            due = uint256(d.clock) + t.appealDecideWindow;
        } else {
            revert WrongStage(d.stage);
        }
        if (block.timestamp < due) revert TooEarly();
        _settleFees(id, t, d, END_DEFAULT, address(0));
        if (t.defaultOutcome == TO_SELLER) {
            if (keccak256(buyerKey) != d.sealedKeyHash) revert BadKey();
            _close(id, d, Stage.Released);
            _pay(id, t.sellerPayout, t.price);
            emit KeyReleased(id, buyerKey);
        } else {
            _close(id, d, Stage.Refunded);
            _pay(id, t.buyerPayment, t.price);
        }
    }

    function refundAfterGrace(Terms calldata t) external {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        if (d.stage != Stage.Rejected) revert WrongStage(d.stage);
        if (block.timestamp < uint256(d.clock) + t.rejectGraceWindow) revert TooEarly();
        _close(id, d, Stage.Refunded);
        _pay(id, t.buyerPayment, t.price);
    }

    function dealOf(bytes32 id) external view returns (Deal memory) {
        return _deals[id];
    }

    function commitmentIdOf(Terms calldata t) external pure returns (bytes32) {
        return _id(t);
    }

    function deliveryHashOf(Delivery calldata dv) external pure returns (bytes32) {
        return _hashDelivery(dv);
    }

    function digestOf(bytes32 structHash) external view returns (bytes32) {
        return _hashTypedData(structHash);
    }

    function _agreeAndFund(Offer calldata o, uint256 carried) internal returns (bytes32 id) {
        Terms calldata t = o.terms;
        id = _id(t);
        Deal storage d = _deals[id];
        if (d.stage != Stage.None) revert WrongStage(d.stage);
        if (block.timestamp >= t.offerExpiresAt) revert TooLate();
        uint256 adjudicatorFee = _checkTerms(t);
        _requireSigned(t.seller, id, o.sellerSignature);
        Agreement calldata ag = o.agreement;
        if (ag.commitmentId != id || ag.buyer != t.buyer) revert BadMessage();
        if (block.timestamp >= ag.expiresAt) revert Expired();
        _requireSigned(
            t.buyer, keccak256(abi.encode(AGREEMENT_TYPEHASH, id, ag.buyer, ag.nonce, ag.expiresAt)), o.agreementSignature
        );
        if (t.primaryAdjudicator != address(0)) {
            Acceptance calldata acc = o.acceptance;
            if (
                acc.commitmentId != id || acc.adjudicator != t.primaryAdjudicator || acc.policyHash != t.policyHash
                    || acc.registryHash != t.registryHash || acc.fee != adjudicatorFee
            ) revert BadMessage();
            if (block.timestamp >= acc.expiresAt) revert Expired();
            _requireSigned(t.primaryAdjudicator, _hashAcceptance(acc), o.acceptanceSignature);
            d.seedCommitment = acc.seedCommitment;
        }
        d.stage = Stage.Held;
        uint256 hold = t.price + _feeTotal(t);
        emit Funded(id, t.buyer, t.seller, hold);
        if (hold > carried) {
            IERC3009(TOKEN).receiveWithAuthorization(
                t.buyerPayment,
                address(this),
                hold - carried,
                o.funding.validAfter,
                o.funding.validBefore,
                id,
                o.funding.signature
            );
        } else {
            _pay(id, t.buyerPayment, carried - hold);
        }
    }

    function _checkTerms(Terms calldata t) internal view returns (uint256 adjudicatorFee) {
        if (
            keccak256(bytes(t.protocolVersion)) != VERSION_HASH || t.token != TOKEN || t.offerExpiresAt >= t.fundBy
                || t.fundBy >= t.deliverBy || t.deliverBy >= t.judgeBy || t.judgeBy >= t.fallbackBy
                || t.appealDecideWindow == 0 || t.appealDecideWindow > type(uint32).max || t.rejectGraceWindow > type(uint32).max
                || t.maxSubmissions == 0
                || (t.maxSubmissions > 1 && t.rejectGraceWindow == 0) || t.defaultOutcome > TO_SELLER
                || t.buyer == address(0) || t.seller == address(0) || t.buyerPayment == address(0)
                || t.sellerPayout == address(0) || t.buyerPayment == address(this) || t.sellerPayout == address(this)
        ) revert BadTerms();
        if (t.primaryAdjudicator == address(0) && (t.fallbackAdjudicator != address(0) || t.appealAdjudicator != address(0))) {
            revert BadTerms();
        }
        for (uint256 i; i < t.extensions.length; ++i) {
            if (t.extensions[i].critical) revert BadTerms();
        }
        for (uint256 i; i < t.fees.length; ++i) {
            if (t.fees[i].paidAt > 63 || t.fees[i].recipient == address(this)) revert BadTerms();
            if (t.fees[i].recipient == address(0)) {
                if (t.primaryAdjudicator == address(0)) revert BadTerms();
                adjudicatorFee += t.fees[i].amount;
            }
        }
    }

    function _settle(
        Terms calldata t,
        Settlement calldata m,
        bytes calldata buyerSignature,
        bytes calldata sellerSignature,
        bytes memory buyerKey
    ) internal {
        bytes32 id = _id(t);
        Deal storage d = _deals[id];
        Stage s = d.stage;
        if (s == Stage.Rejected) {
            if (block.timestamp >= uint256(d.clock) + t.rejectGraceWindow) revert TooLate();
        } else if (s != Stage.Held && s != Stage.Delivered && s != Stage.FallbackJudging && s != Stage.Escalated) {
            revert WrongStage(s);
        }
        if (m.commitmentId != id || m.deliveryHash != d.deliveryHash) revert BadMessage();
        if (block.timestamp >= m.expiresAt) revert Expired();
        uint256 sum;
        for (uint256 i; i < m.payouts.length; ++i) {
            address to = m.payouts[i].account;
            if (to != t.buyerPayment && to != t.sellerPayout) revert BadMessage();
            sum += m.payouts[i].amount;
        }
        if (sum != t.price) revert BadMessage();
        if (m.releaseKey && (d.deliveryHash == bytes32(0) || keccak256(buyerKey) != d.sealedKeyHash)) revert BadKey();
        bytes32 h = _hashSettlement(m);
        _requireSigned(t.buyer, h, buyerSignature);
        _requireSigned(t.seller, h, sellerSignature);
        _settleFees(id, t, d, END_WAIVER, address(0));
        _close(id, d, Stage.Settled);
        for (uint256 i; i < m.payouts.length; ++i) {
            _pay(id, m.payouts[i].account, m.payouts[i].amount);
        }
        if (m.releaseKey) emit KeyReleased(id, buyerKey);
    }

    function _settleFees(bytes32 id, Terms calldata t, Deal storage d, uint8 end, address decider) internal {
        if (d.feesSettled) return;
        d.feesSettled = true;
        uint256 toBuyer;
        for (uint256 i; i < t.fees.length; ++i) {
            Fee calldata f = t.fees[i];
            address to;
            if (f.recipient == address(0)) {
                to = decider;
            } else if (f.paidAt & end != 0) {
                to = f.recipient;
            }
            if (to == address(0)) {
                toBuyer += f.amount;
            } else {
                _pay(id, to, f.amount);
            }
        }
        _pay(id, t.buyerPayment, toBuyer);
    }

    function _close(bytes32 id, Deal storage d, Stage s) internal {
        d.stage = s;
        emit Closed(id, s);
    }

    function _pay(bytes32 id, address to, uint256 amount) internal {
        if (amount == 0) return;
        SafeTransferLib.safeTransfer(TOKEN, to, amount);
        emit Paid(id, to, amount);
    }

    function _judgeDeadline(Terms calldata t, Deal storage d) internal view returns (uint256) {
        return d.attempt == 1 ? t.judgeBy : uint256(d.clock) + (t.judgeBy - t.deliverBy);
    }

    function _fallbackDeadline(Terms calldata t, Deal storage d) internal view returns (uint256) {
        return d.attempt == 1 ? t.fallbackBy : uint256(d.clock) + (t.fallbackBy - t.deliverBy);
    }

    function _feeTotal(Terms calldata t) internal pure returns (uint256 total) {
        for (uint256 i; i < t.fees.length; ++i) {
            total += t.fees[i].amount;
        }
    }

    function _requireSigned(address signer, bytes32 structHash, bytes calldata signature) internal view {
        if (!SignatureCheckerLib.isValidSignatureNowCalldata(signer, _hashTypedData(structHash), signature)) {
            revert BadSignature();
        }
    }

    function _domainNameAndVersion() internal pure override returns (string memory, string memory) {
        return ("Holdback", "0.2");
    }

    function _id(Terms calldata t) internal pure returns (bytes32) {
        bytes32[] memory fees = new bytes32[](t.fees.length);
        for (uint256 i; i < fees.length; ++i) {
            fees[i] = keccak256(abi.encode(FEE_TYPEHASH, t.fees[i].recipient, t.fees[i].amount, t.fees[i].paidAt));
        }
        bytes32[] memory exts = new bytes32[](t.extensions.length);
        for (uint256 i; i < exts.length; ++i) {
            Extension calldata e = t.extensions[i];
            exts[i] = keccak256(abi.encode(EXTENSION_TYPEHASH, keccak256(bytes(e.id)), e.critical, e.bodyHash));
        }
        return keccak256(
            bytes.concat(
                abi.encode(
                    TERMS_TYPEHASH,
                    keccak256(bytes(t.protocolVersion)),
                    t.buyer,
                    t.seller,
                    t.buyerPayment,
                    t.sellerPayout,
                    t.deliverableHash,
                    t.acceptanceHash,
                    t.token,
                    t.price,
                    t.primaryAdjudicator,
                    t.fallbackAdjudicator,
                    t.appealAdjudicator,
                    t.policyHash
                ),
                abi.encode(
                    t.registryHash,
                    keccak256(abi.encodePacked(fees)),
                    t.defaultOutcome,
                    t.offerExpiresAt,
                    t.fundBy,
                    t.deliverBy,
                    t.judgeBy,
                    t.fallbackBy,
                    t.appealDecideWindow,
                    t.rejectGraceWindow,
                    t.maxSubmissions,
                    keccak256(t.buyerEncryptionKey),
                    keccak256(abi.encodePacked(exts)),
                    t.nonce,
                    t.createdAt
                )
            )
        );
    }

    function _hashAcceptance(Acceptance calldata a) internal pure returns (bytes32) {
        return keccak256(
            abi.encode(
                ACCEPTANCE_TYPEHASH,
                a.commitmentId,
                a.adjudicator,
                a.seedCommitment,
                a.policyHash,
                a.registryHash,
                a.fee,
                a.nonce,
                a.expiresAt
            )
        );
    }

    function _hashSealedKeys(SealedKey[] calldata keys) internal pure returns (bytes32) {
        bytes32[] memory h = new bytes32[](keys.length);
        for (uint256 i; i < h.length; ++i) {
            h[i] = keccak256(
                abi.encode(
                    SEALED_KEY_TYPEHASH, keys[i].recipient, keccak256(bytes(keys[i].scheme)), keccak256(keys[i].ciphertext)
                )
            );
        }
        return keccak256(abi.encodePacked(h));
    }

    function _hashDelivery(Delivery calldata dv) internal pure returns (bytes32) {
        bytes32[] memory proofs = new bytes32[](dv.proofs.length);
        for (uint256 i; i < proofs.length; ++i) {
            proofs[i] = keccak256(dv.proofs[i]);
        }
        return keccak256(
            bytes.concat(
                abi.encode(
                    DELIVERY_TYPEHASH,
                    dv.commitmentId,
                    dv.attempt,
                    keccak256(bytes(dv.ciphertextLocation)),
                    dv.ciphertextHash,
                    dv.ciphertextSize,
                    keccak256(bytes(dv.cipher)),
                    dv.plaintextHash
                ),
                abi.encode(
                    keccak256(bytes(dv.plaintextType)),
                    keccak256(bytes(dv.hashFunction)),
                    _hashSealedKeys(dv.adjudicatorKeys),
                    dv.buyerSealedKeyHash,
                    keccak256(
                        abi.encode(
                            BUYER_KEY_TYPEHASH,
                            keccak256(bytes(dv.buyerSealedKey.scheme)),
                            keccak256(dv.buyerSealedKey.ciphertext)
                        )
                    ),
                    keccak256(abi.encodePacked(proofs)),
                    dv.submittedAt
                )
            )
        );
    }

    function _hashDecision(Decision calldata m) internal pure returns (bytes32) {
        return keccak256(
            bytes.concat(
                abi.encode(
                    DECISION_TYPEHASH,
                    m.commitmentId,
                    m.attempt,
                    m.deliveryHash,
                    m.adjudicator,
                    m.role,
                    m.outcome,
                    m.seed,
                    m.policyHash
                ),
                abi.encode(
                    m.registryHash,
                    m.judgmentRecordHash,
                    keccak256(m.buyerKey),
                    _hashSealedKeys(m.escalationKeys),
                    keccak256(abi.encode(BEACON_TYPEHASH, m.beacon.round, m.beacon.value, keccak256(m.beacon.proof))),
                    m.nonce,
                    m.expiresAt
                )
            )
        );
    }

    function _hashSettlement(Settlement calldata m) internal pure returns (bytes32) {
        bytes32[] memory p = new bytes32[](m.payouts.length);
        for (uint256 i; i < p.length; ++i) {
            p[i] = keccak256(abi.encode(PAYOUT_TYPEHASH, m.payouts[i].account, m.payouts[i].amount));
        }
        return keccak256(
            abi.encode(
                SETTLEMENT_TYPEHASH,
                m.commitmentId,
                m.deliveryHash,
                keccak256(abi.encodePacked(p)),
                m.releaseKey,
                m.nonce,
                m.expiresAt
            )
        );
    }
}
