// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

import {Test, Vm} from "forge-std/Test.sol";
import {HoldbackSettlement} from "../src/HoldbackSettlement.sol";
import {IHoldbackSettlement as I} from "../src/IHoldbackSettlement.sol";
import {MockToken, MockBeacon, MockMulticall} from "./Mocks.sol";
import {IHoldbackFunding} from "../src/IHoldbackFunding.sol";
interface IPermit2Domain {
    function DOMAIN_SEPARATOR() external view returns (bytes32);
}

contract HoldbackSettlementTest is Test {
    HoldbackSettlement s;
    MockToken token;
    MockBeacon beacon;
    IPermit2Domain permit2;

    uint256 constant BUYER_PK = 0xB0;
    uint256 constant SELLER_PK = 0x5E;
    uint256 constant PAYMENT_PK = 0xFA;
    uint256 constant PRIMARY_PK = 0xA1;
    uint256 constant FALLBACK_PK = 0xA2;
    uint256 constant APPEAL_PK = 0xA3;
    address buyer;
    address seller;
    address payment;
    address payout = address(0xCAFE);
    address protocolFeeTo = address(0xFEE);
    address primary;
    address fallbackAdj;
    address appeal;

    uint256 constant PRICE = 1000;
    uint256 constant ADJ_FEE = 50;
    uint256 constant PROTOCOL_FEE = 10;
    uint64 constant MARGIN = 30;
    uint64 constant T0 = 10_000;
    bytes constant KEY = hex"0b1ec7";
    bytes32 constant S2 = keccak256("seed for attempt 2");

    function setUp() public {
        vm.warp(T0);
        token = new MockToken();
        beacon = new MockBeacon();
        permit2 = IPermit2Domain(deployCode("out/Permit2.sol/Permit2.json"));
        s = new HoldbackSettlement(address(token), beacon, MARGIN, address(permit2));
        buyer = vm.addr(BUYER_PK);
        seller = vm.addr(SELLER_PK);
        payment = vm.addr(PAYMENT_PK);
        primary = vm.addr(PRIMARY_PK);
        fallbackAdj = vm.addr(FALLBACK_PK);
        appeal = vm.addr(APPEAL_PK);
        token.mint(payment, 1_000_000);
    }

    function _terms() internal view returns (I.Terms memory t) {
        I.Fee[] memory fees = new I.Fee[](2);
        fees[0] = I.Fee(address(0), ADJ_FEE, 0);
        fees[1] = I.Fee(protocolFeeTo, PROTOCOL_FEE, 1 | 2 | 4);
        t.protocolVersion = "0.2";
        t.buyer = buyer;
        t.seller = seller;
        t.buyerPayment = payment;
        t.sellerPayout = payout;
        t.deliverableHash = keccak256("work");
        t.acceptanceHash = keccak256("criteria");
        t.token = address(token);
        t.price = PRICE;
        t.primaryAdjudicator = primary;
        t.fallbackAdjudicator = fallbackAdj;
        t.appealAdjudicator = appeal;
        t.policyHash = keccak256("policy");
        t.registryHash = keccak256("registry");
        t.fees = fees;
        t.offerExpiresAt = T0 + 100;
        t.fundBy = T0 + 200;
        t.deliverBy = T0 + 300;
        t.judgeBy = T0 + 400;
        t.fallbackBy = T0 + 500;
        t.appealDecideWindow = 100;
        t.maxSubmissions = 1;
        t.buyerEncryptionKey = hex"0102";
        t.nonce = keccak256("terms nonce");
        t.createdAt = T0;
    }

    function _unadjudicated(uint8 defaultOutcome) internal view returns (I.Terms memory t) {
        t = _terms();
        t.primaryAdjudicator = address(0);
        t.fallbackAdjudicator = address(0);
        t.appealAdjudicator = address(0);
        I.Fee[] memory fees = new I.Fee[](1);
        fees[0] = I.Fee(protocolFeeTo, PROTOCOL_FEE, 4 | 16);
        t.fees = fees;
        t.defaultOutcome = defaultOutcome;
    }

    function _sign(uint256 pk, bytes32 structHash) internal view returns (bytes memory) {
        (uint8 v, bytes32 r, bytes32 sg) = vm.sign(pk, s.digestOf(structHash));
        return abi.encodePacked(r, sg, v);
    }

    function _offer(I.Terms memory t) internal view returns (I.Offer memory o) {
        uint256 hold = t.price;
        for (uint256 i; i < t.fees.length; ++i) {
            hold += t.fees[i].amount;
        }
        return _offerFor(t, hold);
    }

    function _offerFor(I.Terms memory t, uint256 owed) internal view returns (I.Offer memory o) {
        bytes32 id = s.commitmentIdOf(t);
        o.terms = t;
        o.sellerSignature = _sign(SELLER_PK, id);
        o.acceptance = I.Acceptance(
            id, primary, keccak256(abi.encodePacked(keccak256(abi.encodePacked(S2)))), t.policyHash, t.registryHash,
            ADJ_FEE, keccak256("acc"), T0 + 150
        );
        o.acceptanceSignature = _sign(PRIMARY_PK, _hAcceptance(o.acceptance));
        o.agreement = I.Agreement(id, buyer, keccak256("agree"), T0 + 150);
        o.agreementSignature = _sign(BUYER_PK, _hAgreement(o.agreement));
        bytes32 auth =
            keccak256(abi.encode(token.RECEIVE_TYPEHASH(), payment, address(s.FUNDING()), owed, 0, T0 + 200, id));
        (uint8 v, bytes32 r, bytes32 sg) = vm.sign(PAYMENT_PK, token.digest(auth));
        o.funding = IHoldbackFunding.Funding(0, 0, T0 + 200, abi.encodePacked(r, sg, v));
    }

    function _fund(I.Terms memory t) internal returns (bytes32) {
        return s.agreeAndFund(_offer(t));
    }

    function _delivery(bytes32 id, uint8 attempt) internal view returns (I.Delivery memory dv) {
        I.SealedKey[] memory keys = new I.SealedKey[](1);
        keys[0] = I.SealedKey(primary, "x25519-xsalsa20poly1305", hex"aa");
        dv.commitmentId = id;
        dv.attempt = attempt;
        dv.ciphertextLocation = "ipfs://work";
        dv.ciphertextHash = keccak256(abi.encode("ct", attempt));
        dv.ciphertextSize = 100;
        dv.cipher = "aes-256-gcm";
        dv.plaintextHash = keccak256(abi.encode("pt", attempt));
        dv.plaintextType = "text/csv";
        dv.hashFunction = "sha-256";
        dv.adjudicatorKeys = keys;
        dv.buyerSealedKeyHash = keccak256(KEY);
        dv.buyerSealedKey = I.BuyerKey("x25519-xsalsa20poly1305", KEY);
        dv.submittedAt = uint64(block.timestamp);
    }

    function _deliver(I.Terms memory t, uint8 attempt) internal returns (bytes32 dh) {
        I.Delivery memory dv = _delivery(s.commitmentIdOf(t), attempt);
        dh = s.deliveryHashOf(dv);
        s.deliver(t, dv, _sign(SELLER_PK, dh));
    }

    function _decision(I.Terms memory t, uint8 role, uint8 outcome) internal view returns (I.Decision memory m) {
        bytes32 id = s.commitmentIdOf(t);
        I.Deal memory d = s.dealOf(id);
        m.commitmentId = id;
        m.attempt = d.attempt;
        m.deliveryHash = d.deliveryHash;
        m.adjudicator = role == 0 ? primary : role == 1 ? fallbackAdj : appeal;
        m.role = role;
        m.outcome = outcome;
        m.policyHash = t.policyHash;
        m.registryHash = t.registryHash;
        m.judgmentRecordHash = keccak256("record");
        m.nonce = keccak256(abi.encode("decision", role, d.attempt));
        m.expiresAt = uint64(block.timestamp + 50);
        if (outcome == 0) m.buyerKey = KEY;
        if (outcome == 2) {
            m.escalationKeys = new I.SealedKey[](1);
            m.escalationKeys[0] = I.SealedKey(appeal, "x25519-xsalsa20poly1305", hex"bb");
        }
        if (role == 0) {
            m.seed = d.attempt == 1 ? keccak256(abi.encodePacked(S2)) : S2;
        } else {
            uint256 base = role == 1 ? (d.attempt == 1 ? t.judgeBy : d.clock + (t.judgeBy - t.deliverBy)) : d.clock;
            uint64 round = beacon.roundAt(base + MARGIN);
            bytes32 value = beacon.beaconValue(round, abi.encode(round));
            m.beacon = I.Beacon(round, value, abi.encode(round));
            m.seed = keccak256(abi.encode(id, role, d.attempt, value));
        }
    }

    function _decide(I.Terms memory t, I.Decision memory m) internal {
        uint256 pk = m.role == 0 ? PRIMARY_PK : m.role == 1 ? FALLBACK_PK : APPEAL_PK;
        s.decide(t, m, _sign(pk, _hDecision(m)));
    }

    function _accept(I.Terms memory t) internal {
        bytes32 id = s.commitmentIdOf(t);
        I.Deal memory d = s.dealOf(id);
        I.Accept memory a = I.Accept(id, buyer, d.attempt, d.deliveryHash, keccak256("accept"), uint64(block.timestamp + 50));
        s.accept(t, a, _sign(BUYER_PK, _hAccept(a)), KEY);
    }

    function _settlement(I.Terms memory t, uint256 toSeller, bool releaseKey)
        internal
        view
        returns (I.Settlement memory m, bytes memory bs, bytes memory ss)
    {
        bytes32 id = s.commitmentIdOf(t);
        I.Payout[] memory p = new I.Payout[](2);
        p[0] = I.Payout(payout, toSeller);
        p[1] = I.Payout(payment, t.price - toSeller);
        m = I.Settlement(id, s.dealOf(id).deliveryHash, p, releaseKey, keccak256("settle"), uint64(block.timestamp + 50));
        bs = _sign(BUYER_PK, _hSettlement(m));
        ss = _sign(SELLER_PK, _hSettlement(m));
    }

    function _assertEmpty() internal view {
        assertEq(token.balanceOf(address(s)), 0, "the hold is fully paid out");
    }

    function test_primaryAccepts() public {
        I.Terms memory t = _terms();
        bytes32 id = _fund(t);
        assertEq(token.balanceOf(address(s)), PRICE + ADJ_FEE + PROTOCOL_FEE);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 0));
        assertEq(uint8(s.dealOf(id).stage), uint8(I.Stage.Released));
        assertEq(token.balanceOf(payout), PRICE);
        assertEq(token.balanceOf(primary), ADJ_FEE);
        assertEq(token.balanceOf(protocolFeeTo), PROTOCOL_FEE);
        _assertEmpty();
    }

    function test_rejectWithoutGraceRefunds() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 1));
        assertEq(token.balanceOf(payment), 1_000_000 - ADJ_FEE - PROTOCOL_FEE);
        assertEq(token.balanceOf(primary), ADJ_FEE);
        _assertEmpty();
    }

    function test_graceThenBuyerAccepts() public {
        I.Terms memory t = _terms();
        t.rejectGraceWindow = 1000;
        bytes32 id = _fund(t);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 1));
        assertEq(uint8(s.dealOf(id).stage), uint8(I.Stage.Rejected));
        assertEq(token.balanceOf(address(s)), PRICE);
        _accept(t);
        assertEq(token.balanceOf(payout), PRICE);
        assertEq(token.balanceOf(primary), ADJ_FEE);
        _assertEmpty();
    }

    function test_graceEndsInRefund() public {
        I.Terms memory t = _terms();
        t.rejectGraceWindow = 1000;
        _fund(t);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 1));
        vm.expectRevert(I.TooEarly.selector);
        s.refundAfterGrace(t);
        vm.warp(block.timestamp + 1000);
        s.refundAfterGrace(t);
        assertEq(token.balanceOf(payment), 1_000_000 - ADJ_FEE - PROTOCOL_FEE);
        _assertEmpty();
    }

    function test_retryJudgedUnderItsOwnSeed() public {
        I.Terms memory t = _terms();
        t.maxSubmissions = 2;
        t.rejectGraceWindow = 1000;
        bytes32 id = _fund(t);
        _deliver(t, 1);
        I.Decision memory first = _decision(t, 0, 1);
        _decide(t, first);
        vm.warp(block.timestamp + 10);
        _deliver(t, 2);
        I.Decision memory reused = _decision(t, 0, 0);
        reused.seed = first.seed;
        bytes memory sig = _sign(PRIMARY_PK, _hDecision(reused));
        vm.expectRevert(I.BadSeed.selector);
        s.decide(t, reused, sig);
        _decide(t, _decision(t, 0, 0));
        assertEq(uint8(s.dealOf(id).stage), uint8(I.Stage.Released));
        assertEq(token.balanceOf(payout), PRICE);
        assertEq(token.balanceOf(primary), ADJ_FEE);
        _assertEmpty();
    }

    function test_noRetryBeyondTheCount() public {
        I.Terms memory t = _terms();
        t.rejectGraceWindow = 1000;
        _fund(t);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 1));
        I.Delivery memory dv = _delivery(s.commitmentIdOf(t), 2);
        bytes memory sig = _sign(SELLER_PK, s.deliveryHashOf(dv));
        vm.expectRevert(abi.encodeWithSelector(I.WrongStage.selector, I.Stage.Rejected));
        s.deliver(t, dv, sig);
    }

    function test_fallbackDecidesWithBeaconSeed() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        vm.expectRevert(I.TooEarly.selector);
        s.triggerFallback(t);
        vm.warp(t.judgeBy);
        s.triggerFallback(t);
        _decide(t, _decision(t, 1, 0));
        assertEq(token.balanceOf(fallbackAdj), ADJ_FEE);
        assertEq(token.balanceOf(payout), PRICE);
        _assertEmpty();
    }

    function test_escalationThenAppealRejects() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 2));
        assertEq(token.balanceOf(primary), 0, "an escalation earns nothing");
        _decide(t, _decision(t, 2, 1));
        assertEq(token.balanceOf(appeal), ADJ_FEE);
        _assertEmpty();
    }

    function test_silentAppealDefaults() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 2));
        vm.warp(block.timestamp + 100);
        s.triggerDefault(t, "");
        assertEq(token.balanceOf(payment), 1_000_000);
        _assertEmpty();
    }

    function test_reclaimWithoutDelivery() public {
        I.Terms memory t = _terms();
        _fund(t);
        vm.expectRevert(I.TooEarly.selector);
        s.reclaim(t);
        vm.warp(t.deliverBy);
        s.reclaim(t);
        assertEq(token.balanceOf(payment), 1_000_000);
        _assertEmpty();
    }

    function test_waiverSplitsAsAgreed() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        (I.Settlement memory m, bytes memory bs, bytes memory ss) = _settlement(t, 700, true);
        s.settle(t, m, bs, ss, KEY);
        assertEq(token.balanceOf(payout), 700);
        assertEq(token.balanceOf(payment), 1_000_000 - 700);
        _assertEmpty();
    }

    function test_waiverNeedsBothSignatures() public {
        I.Terms memory t = _terms();
        _fund(t);
        (I.Settlement memory m, bytes memory bs,) = _settlement(t, 0, false);
        vm.expectRevert(I.BadSignature.selector);
        s.settle(t, m, bs, bs, "");
    }

    function test_replaceIsAtomic() public {
        I.Terms memory t = _terms();
        bytes32 oldId = _fund(t);
        (I.Settlement memory m, bytes memory bs, bytes memory ss) = _settlement(t, 0, false);
        I.Terms memory n = _terms();
        n.price = 2000;
        n.nonce = keccak256("new terms");
        bytes32 newId = s.replace(t, m, bs, ss, _offer(n));
        assertEq(uint8(s.dealOf(oldId).stage), uint8(I.Stage.Settled));
        assertEq(uint8(s.dealOf(newId).stage), uint8(I.Stage.Held));
        assertEq(token.balanceOf(address(s)), 2000 + ADJ_FEE + PROTOCOL_FEE);
    }

    function test_withoutAdjudicationBuyerAccepts() public {
        I.Terms memory t = _unadjudicated(0);
        _fund(t);
        _deliver(t, 1);
        _accept(t);
        assertEq(token.balanceOf(payout), PRICE);
        assertEq(token.balanceOf(protocolFeeTo), PROTOCOL_FEE);
        _assertEmpty();
    }

    function test_withoutAdjudicationDefaultPaysSeller() public {
        I.Terms memory t = _unadjudicated(1);
        _fund(t);
        _deliver(t, 1);
        vm.warp(t.judgeBy);
        vm.expectRevert(I.BadKey.selector);
        s.triggerDefault(t, hex"00");
        s.triggerDefault(t, KEY);
        assertEq(token.balanceOf(payout), PRICE);
        assertEq(token.balanceOf(protocolFeeTo), PROTOCOL_FEE);
        _assertEmpty();
    }

    function test_withoutAdjudicationDefaultRefunds() public {
        I.Terms memory t = _unadjudicated(0);
        _fund(t);
        _deliver(t, 1);
        vm.warp(t.judgeBy);
        s.triggerDefault(t, "");
        assertEq(token.balanceOf(payment), 1_000_000 - PROTOCOL_FEE, "the fee the terms pay at a default");
        assertEq(token.balanceOf(protocolFeeTo), PROTOCOL_FEE);
        _assertEmpty();
    }

    function test_acceptNeedsTheCommittedKey() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        I.Decision memory m = _decision(t, 0, 0);
        m.buyerKey = hex"bad0";
        bytes memory sig = _sign(PRIMARY_PK, _hDecision(m));
        vm.expectRevert(I.BadKey.selector);
        s.decide(t, m, sig);
    }

    function test_refusesTermsItCannotProcess() public {
        I.Terms memory t = _terms();
        t.protocolVersion = "0.8";
        _expectBadTerms(t);
        t = _terms();
        t.judgeBy = t.deliverBy;
        _expectBadTerms(t);
        t = _terms();
        t.maxSubmissions = 2;
        _expectBadTerms(t);
        t = _terms();
        t.appealDecideWindow = 0;
        _expectBadTerms(t);
        t = _terms();
        t.appealDecideWindow = uint64(type(uint32).max) + 1;
        _expectBadTerms(t);
        t = _terms();
        t.rejectGraceWindow = uint64(type(uint32).max) + 1;
        _expectBadTerms(t);
        t = _unadjudicated(0);
        t.appealAdjudicator = appeal;
        _expectBadTerms(t);
        t = _terms();
        t.extensions = new I.Extension[](1);
        t.extensions[0] = I.Extension("unknown", true, bytes32(0));
        _expectBadTerms(t);
        t = _terms();
        t.sellerPayout = address(s);
        _expectBadTerms(t);
        t = _terms();
        t.fees[1].paidAt = 64;
        _expectBadTerms(t);
    }

    function test_zeroBeaconMarginOnlyOnALocalChain() public {
        vm.chainId(11155111);
        vm.expectRevert(I.ZeroArgument.selector);
        new HoldbackSettlement(address(token), beacon, 0, address(0));
        vm.chainId(31337);
        new HoldbackSettlement(address(token), beacon, 0, address(0));
    }

    function test_buyerAcceptsDuringFallbackTurn() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        vm.warp(t.judgeBy);
        s.triggerFallback(t);
        _accept(t);
        assertEq(token.balanceOf(payout), PRICE);
        assertEq(token.balanceOf(fallbackAdj), 0, "no adjudicator decided");
        _assertEmpty();
    }

    function test_eventsReplayTheDeal() public {
        I.Terms memory t = _terms();
        vm.recordLogs();
        bytes32 id = _fund(t);
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 0));
        Vm.Log[] memory logs = vm.getRecordedLogs();
        uint256 paid;
        uint8 stage;
        bool keyReleased;
        for (uint256 i; i < logs.length; ++i) {
            if (logs[i].emitter != address(s)) continue;
            assertEq(logs[i].topics[1], id, "every event names the deal");
            bytes32 sig = logs[i].topics[0];
            if (sig == I.Paid.selector) paid += abi.decode(logs[i].data, (uint256));
            if (sig == I.Closed.selector) stage = abi.decode(logs[i].data, (uint8));
            if (sig == I.KeyReleased.selector) keyReleased = true;
        }
        assertEq(paid, PRICE + ADJ_FEE + PROTOCOL_FEE, "the events account for the whole hold");
        assertEq(stage, uint8(s.dealOf(id).stage));
        assertTrue(keyReleased);
    }

    function _variation(I.Terms memory t, I.Terms memory n)
        internal
        view
        returns (I.Variation memory v, bytes memory bs, bytes memory ss)
    {
        v = I.Variation(s.commitmentIdOf(t), s.commitmentIdOf(n), keccak256("vary"), uint64(block.timestamp + 50));
        bytes32 h = keccak256(
            abi.encode(
                keccak256("Variation(bytes32 commitmentId,bytes32 nextCommitmentId,bytes32 nonce,uint64 expiresAt)"),
                v.commitmentId,
                v.nextCommitmentId,
                v.nonce,
                v.expiresAt
            )
        );
        bs = _sign(BUYER_PK, h);
        ss = _sign(SELLER_PK, h);
    }

    function test_variationFundsOnlyTheDifference() public {
        I.Terms memory t = _terms();
        bytes32 oldId = _fund(t);
        I.Terms memory n = _terms();
        n.deliverBy = t.deliverBy + 1000;
        n.judgeBy = t.judgeBy + 1000;
        n.fallbackBy = t.fallbackBy + 1000;
        n.price = PRICE + 200;
        n.nonce = keccak256("varied terms");
        (I.Variation memory v, bytes memory bs, bytes memory ss) = _variation(t, n);
        bytes32 newId = s.vary(t, v, bs, ss, _offerFor(n, 200));
        assertEq(uint8(s.dealOf(oldId).stage), uint8(I.Stage.Varied));
        assertEq(uint8(s.dealOf(newId).stage), uint8(I.Stage.Held));
        assertEq(token.balanceOf(address(s)), PRICE + 200 + ADJ_FEE + PROTOCOL_FEE);
        assertEq(token.balanceOf(payment), 1_000_000 - PRICE - 200 - ADJ_FEE - PROTOCOL_FEE);
        vm.warp(t.deliverBy + 10);
        _deliver(n, 1);
        _decide(n, _decision(n, 0, 0));
        assertEq(token.balanceOf(payout), PRICE + 200);
        _assertEmpty();
    }

    function test_variationRefundsASmallerHold() public {
        I.Terms memory t = _terms();
        _fund(t);
        I.Terms memory n = _terms();
        n.price = PRICE - 300;
        n.nonce = keccak256("cheaper terms");
        (I.Variation memory v, bytes memory bs, bytes memory ss) = _variation(t, n);
        s.vary(t, v, bs, ss, _offerFor(n, 0));
        assertEq(token.balanceOf(payment), 1_000_000 - (PRICE - 300) - ADJ_FEE - PROTOCOL_FEE);
        assertEq(token.balanceOf(address(s)), PRICE - 300 + ADJ_FEE + PROTOCOL_FEE);
    }

    function test_variationNeedsBothAndNoDelivery() public {
        I.Terms memory t = _terms();
        _fund(t);
        I.Terms memory n = _terms();
        n.nonce = keccak256("other terms");
        (I.Variation memory v, bytes memory bs,) = _variation(t, n);
        I.Offer memory o = _offerFor(n, 0);
        vm.expectRevert(I.BadSignature.selector);
        s.vary(t, v, bs, bs, o);
        _deliver(t, 1);
        (I.Variation memory v2, bytes memory bs2, bytes memory ss2) = _variation(t, n);
        vm.expectRevert(abi.encodeWithSelector(I.WrongStage.selector, I.Stage.Delivered));
        s.vary(t, v2, bs2, ss2, o);
    }

    function test_lateWorkSettlesWithItsKey() public {
        I.Terms memory t = _terms();
        bytes32 id = _fund(t);
        vm.warp(t.deliverBy + 60);
        I.Delivery memory dv = _delivery(id, 1);
        bytes32 dh = s.deliveryHashOf(dv);
        bytes memory ds = _sign(SELLER_PK, dh);
        I.Payout[] memory p = new I.Payout[](2);
        p[0] = I.Payout(payout, 900);
        p[1] = I.Payout(payment, 100);
        I.Settlement memory m = I.Settlement(id, dh, p, true, keccak256("late"), uint64(block.timestamp + 50));
        bytes memory bs = _sign(BUYER_PK, _hSettlement(m));
        bytes memory ss = _sign(SELLER_PK, _hSettlement(m));
        vm.expectRevert(I.BadSignature.selector);
        s.settleLate(t, m, bs, ss, dv, bs, KEY);
        s.settleLate(t, m, bs, ss, dv, ds, KEY);
        assertEq(uint8(s.dealOf(id).stage), uint8(I.Stage.Settled));
        assertEq(token.balanceOf(payout), 900);
        _assertEmpty();
    }

    function test_deliverAndDecideInOneTransaction() public {
        I.Terms memory t = _terms();
        bytes32 id = _fund(t);
        I.Delivery memory dv = _delivery(id, 1);
        bytes32 dh = s.deliveryHashOf(dv);
        bytes memory ds = _sign(SELLER_PK, dh);
        I.Decision memory m = _decision(t, 0, 0);
        m.attempt = 1;
        m.deliveryHash = dh;
        m.seed = keccak256(abi.encodePacked(S2));
        bytes memory ms = _sign(PRIMARY_PK, _hDecision(m));
        bytes[] memory calls = new bytes[](2);
        calls[0] = abi.encodeCall(s.deliver, (t, dv, ds));
        calls[1] = abi.encodeCall(s.decide, (t, m, ms));
        new MockMulticall().aggregate(address(s), calls);
        assertEq(uint8(s.dealOf(id).stage), uint8(I.Stage.Released));
        assertEq(token.balanceOf(payout), PRICE);
        _assertEmpty();
    }

    function _permit2Funding(bytes32 id, uint256 owed) internal view returns (IHoldbackFunding.Funding memory) {
        bytes32 permissions = keccak256(
            abi.encode(keccak256("TokenPermissions(address token,uint256 amount)"), address(token), owed)
        );
        bytes32 typehash = keccak256(
            "PermitWitnessTransferFrom(TokenPermissions permitted,address spender,uint256 nonce,uint256 deadline,HoldbackFunding witness)HoldbackFunding(bytes32 commitmentId)TokenPermissions(address token,uint256 amount)"
        );
        bytes32 witness = keccak256(abi.encode(keccak256("HoldbackFunding(bytes32 commitmentId)"), id));
        bytes32 structHash =
            keccak256(abi.encode(typehash, permissions, address(s.FUNDING()), uint256(id), T0 + 200, witness));
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", permit2.DOMAIN_SEPARATOR(), structHash));
        (uint8 v, bytes32 r, bytes32 sg) = vm.sign(PAYMENT_PK, digest);
        return IHoldbackFunding.Funding(1, 0, T0 + 200, abi.encodePacked(r, sg, v));
    }

    function test_fundsThroughPermit2() public {
        I.Terms memory t = _terms();
        bytes32 id = s.commitmentIdOf(t);
        vm.prank(payment);
        token.approve(address(permit2), type(uint256).max);
        I.Offer memory o = _offer(t);
        o.funding = _permit2Funding(id, PRICE + ADJ_FEE + PROTOCOL_FEE);
        s.agreeAndFund(o);
        assertEq(token.balanceOf(address(s)), PRICE + ADJ_FEE + PROTOCOL_FEE);
        assertEq(token.balanceOf(address(s.FUNDING())), 0, "the adapter holds nothing");
        _deliver(t, 1);
        _decide(t, _decision(t, 0, 0));
        assertEq(token.balanceOf(payout), PRICE);
        _assertEmpty();
    }

    function test_permit2SignatureIsBoundToTheDeal() public {
        I.Terms memory t = _terms();
        vm.prank(payment);
        token.approve(address(permit2), type(uint256).max);
        I.Offer memory o = _offer(t);
        o.funding = _permit2Funding(keccak256("another deal"), PRICE + ADJ_FEE + PROTOCOL_FEE);
        vm.expectRevert();
        s.agreeAndFund(o);
    }

    function test_onlyTheSettlementCanPull() public {
        IHoldbackFunding f = s.FUNDING();
        IHoldbackFunding.Funding memory none;
        vm.expectRevert(IHoldbackFunding.NotSettlement.selector);
        f.pull(payment, 1, bytes32(0), none);
    }

    function test_unknownFundingMethodRefused() public {
        I.Terms memory t = _terms();
        I.Offer memory o = _offer(t);
        o.funding.method = 2;
        vm.expectRevert(IHoldbackFunding.UnknownMethod.selector);
        s.agreeAndFund(o);
    }

    function test_ignoresANonCriticalExtension() public {
        I.Terms memory t = _terms();
        t.extensions = new I.Extension[](1);
        t.extensions[0] = I.Extension("note", false, keccak256("body"));
        _fund(t);
    }

    function test_noEscalationWithoutAnAppealAdjudicator() public {
        I.Terms memory t = _terms();
        t.appealAdjudicator = address(0);
        _fund(t);
        _deliver(t, 1);
        I.Decision memory m = _decision(t, 0, 2);
        m.adjudicator = primary;
        bytes memory sig = _sign(PRIMARY_PK, _hDecision(m));
        vm.expectRevert(I.BadMessage.selector);
        s.decide(t, m, sig);
    }

    function test_lateDecisionRefused() public {
        I.Terms memory t = _terms();
        _fund(t);
        _deliver(t, 1);
        vm.warp(t.judgeBy);
        I.Decision memory m = _decision(t, 0, 0);
        bytes memory sig = _sign(PRIMARY_PK, _hDecision(m));
        vm.expectRevert(I.TooLate.selector);
        s.decide(t, m, sig);
    }

    function test_fundsOnlyOnce() public {
        I.Terms memory t = _terms();
        I.Offer memory o = _offer(t);
        s.agreeAndFund(o);
        vm.expectRevert(abi.encodeWithSelector(I.WrongStage.selector, I.Stage.Held));
        s.agreeAndFund(o);
    }

    function test_commitmentIdIsTheEip712StructHash() public view {
        I.Terms memory t = _terms();
        assertEq(s.commitmentIdOf(t), _hTerms(t));
    }

    function _expectBadTerms(I.Terms memory t) internal {
        I.Offer memory o = _offer(t);
        vm.expectRevert(I.BadTerms.selector);
        s.agreeAndFund(o);
    }

    function _hAgreement(I.Agreement memory a) internal pure returns (bytes32) {
        return keccak256(
            abi.encode(
                keccak256("Agreement(bytes32 commitmentId,address buyer,bytes32 nonce,uint64 expiresAt)"),
                a.commitmentId,
                a.buyer,
                a.nonce,
                a.expiresAt
            )
        );
    }

    function _hAcceptance(I.Acceptance memory a) internal pure returns (bytes32) {
        return keccak256(
            abi.encode(
                keccak256(
                    "Acceptance(bytes32 commitmentId,address adjudicator,bytes32 seedCommitment,bytes32 policyHash,bytes32 registryHash,uint256 fee,bytes32 nonce,uint64 expiresAt)"
                ),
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

    function _hAccept(I.Accept memory a) internal pure returns (bytes32) {
        return keccak256(
            abi.encode(
                keccak256(
                    "Accept(bytes32 commitmentId,address buyer,uint8 attempt,bytes32 deliveryHash,bytes32 nonce,uint64 expiresAt)"
                ),
                a.commitmentId,
                a.buyer,
                a.attempt,
                a.deliveryHash,
                a.nonce,
                a.expiresAt
            )
        );
    }

    function _hSettlement(I.Settlement memory m) internal pure returns (bytes32) {
        bytes32[] memory p = new bytes32[](m.payouts.length);
        for (uint256 i; i < p.length; ++i) {
            p[i] = keccak256(
                abi.encode(keccak256("Payout(address account,uint256 amount)"), m.payouts[i].account, m.payouts[i].amount)
            );
        }
        return keccak256(
            abi.encode(
                keccak256(
                    "Settlement(bytes32 commitmentId,bytes32 deliveryHash,Payout[] payouts,bool releaseKey,bytes32 nonce,uint64 expiresAt)Payout(address account,uint256 amount)"
                ),
                m.commitmentId,
                m.deliveryHash,
                keccak256(abi.encodePacked(p)),
                m.releaseKey,
                m.nonce,
                m.expiresAt
            )
        );
    }

    function _hKeys(I.SealedKey[] memory k) internal pure returns (bytes32) {
        bytes32[] memory h = new bytes32[](k.length);
        for (uint256 i; i < h.length; ++i) {
            h[i] = keccak256(
                abi.encode(
                    keccak256("SealedKey(address recipient,string scheme,bytes ciphertext)"),
                    k[i].recipient,
                    keccak256(bytes(k[i].scheme)),
                    keccak256(k[i].ciphertext)
                )
            );
        }
        return keccak256(abi.encodePacked(h));
    }

    function _hDecision(I.Decision memory m) internal pure returns (bytes32) {
        bytes32 typehash = keccak256(
            "Decision(bytes32 commitmentId,uint8 attempt,bytes32 deliveryHash,address adjudicator,uint8 role,uint8 outcome,bytes32 seed,bytes32 policyHash,bytes32 registryHash,bytes32 judgmentRecordHash,bytes buyerKey,SealedKey[] escalationKeys,Beacon beacon,bytes32 nonce,uint64 expiresAt)Beacon(uint64 round,bytes32 value,bytes proof)SealedKey(address recipient,string scheme,bytes ciphertext)"
        );
        bytes32 beaconHash = keccak256(
            abi.encode(
                keccak256("Beacon(uint64 round,bytes32 value,bytes proof)"),
                m.beacon.round,
                m.beacon.value,
                keccak256(m.beacon.proof)
            )
        );
        return keccak256(
            bytes.concat(
                abi.encode(
                    typehash, m.commitmentId, m.attempt, m.deliveryHash, m.adjudicator, m.role, m.outcome, m.seed
                ),
                abi.encode(
                    m.policyHash,
                    m.registryHash,
                    m.judgmentRecordHash,
                    keccak256(m.buyerKey),
                    _hKeys(m.escalationKeys),
                    beaconHash,
                    m.nonce,
                    m.expiresAt
                )
            )
        );
    }

    function _hTerms(I.Terms memory t) internal pure returns (bytes32) {
        bytes32 typehash = keccak256(
            "Terms(string protocolVersion,address buyer,address seller,address buyerPayment,address sellerPayout,bytes32 deliverableHash,bytes32 acceptanceHash,address token,uint256 price,address primaryAdjudicator,address fallbackAdjudicator,address appealAdjudicator,bytes32 policyHash,bytes32 registryHash,Fee[] fees,uint8 defaultOutcome,uint64 offerExpiresAt,uint64 fundBy,uint64 deliverBy,uint64 judgeBy,uint64 fallbackBy,uint64 appealDecideWindow,uint64 rejectGraceWindow,uint8 maxSubmissions,bytes buyerEncryptionKey,Extension[] extensions,bytes32 nonce,uint64 createdAt)Extension(string id,bool critical,bytes32 bodyHash)Fee(address recipient,uint256 amount,uint8 paidAt)"
        );
        bytes32[] memory f = new bytes32[](t.fees.length);
        for (uint256 i; i < f.length; ++i) {
            f[i] = keccak256(
                abi.encode(
                    keccak256("Fee(address recipient,uint256 amount,uint8 paidAt)"),
                    t.fees[i].recipient,
                    t.fees[i].amount,
                    t.fees[i].paidAt
                )
            );
        }
        bytes32[] memory e = new bytes32[](t.extensions.length);
        for (uint256 i; i < e.length; ++i) {
            e[i] = keccak256(
                abi.encode(
                    keccak256("Extension(string id,bool critical,bytes32 bodyHash)"),
                    keccak256(bytes(t.extensions[i].id)),
                    t.extensions[i].critical,
                    t.extensions[i].bodyHash
                )
            );
        }
        bytes memory head = abi.encode(
            typehash,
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
        );
        bytes memory tail = abi.encode(
            t.registryHash,
            keccak256(abi.encodePacked(f)),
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
            keccak256(abi.encodePacked(e)),
            t.nonce,
            t.createdAt
        );
        return keccak256(bytes.concat(head, tail));
    }
}
