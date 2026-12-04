/** @description SN-12726. Synchronous Generate Offer entry point for the UW approval component. */
public with sharing class SALPLOfferController {
    /** @description Run a fresh Exposure/BRE attempt without rolling back its audit records. */
    @AuraEnabled
    public static Map<String, Object> generateOffer(Id loanApplicationId) {
        return SALPLOfferService.generateOffer(loanApplicationId);
    }
}