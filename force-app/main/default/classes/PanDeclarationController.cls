/**
** @author        Bhavesh
** @date          11/11/2025 
** @description   this class is uesd for controller of pandeclarationpage
** Modification Log:
** Test class : PanDeclarationControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bhavesh Sharma          11/11/2025    UDBTEY-10478      Initial Version
**
*/
public with sharing class PanDeclarationController {
    /**
     * @description Controller for PAN Declaration PDF page that loads applicant and address data
     * @author Agentforce
     * @since 2025-12-11
     */
    // Backing fields exposed to VF
    /**
     * @description Applicant record used for rendering the PAN declaration details.
     */
    public Applicant__c applicant { get; private set; }
    /**
     * @description Formatted current address string shown on the PAN declaration page.
     */
    public String currentAddress { get; private set; }

    /**
     * @description Constructor that reads applicantId from URL params, queries Applicant and Address
     * @author Agentforce
     * @since 2025-12-11
     */
    public PanDeclarationController() {
        Id applicantId = null;
        try {
            String param = ApexPages.currentPage() != null ? ApexPages.currentPage().getParameters().get('applicantId') : null;
            if (String.isNotBlank(param)) {
                // Accept both 15/18 char Ids
                applicantId = (Id) param;
            }
        } catch (Exception e) {
            // Ignore invalid Id formats; leave applicantId as null
        }

        if (applicantId == null) {
            this.applicant = new Applicant__c();
            this.currentAddress = '';
            return;
        }

        // Query Applicant fields used on the page
        this.applicant = [
            SELECT Id, Name, Applicant_Full_Name__c, Father_Name__c, Spouse_Name__c,
                   PAN_ID__c, Name_as_per_PAN__c, DOB_as_per_PAN__c, Date_of_Birth__c,
                   Father_Name_as_per_PAN__c, Spouse_Name_as_per_PAN__c
            FROM Applicant__c
            WHERE Id = :applicantId
            WITH USER_MODE
            LIMIT 1
        ];

        // Query current active address for the applicant
        List<Address__c> currentAddresses = [
            SELECT Id, Address_Line_1__c, Address_Line_2__c, Address_Line_3__c,
                   City__c, State__c, Zip_Code_Value__c
            FROM Address__c
            WHERE Applicant__c = :applicantId
              AND Address_Type__c = 'Current'
              AND Is_Active__c = true
              WITH USER_MODE
            LIMIT 1
        ];

        this.currentAddress = buildAddressString(currentAddresses);
    }

    /**
     * @description Helper to build single-line address string from address components
     * @param addrs List of Address__c records
     * @return Formatted address string
     * @author Agentforce
     * @since 2025-12-11
     */
    private String buildAddressString(List<Address__c> addrs) {
        if (addrs == null || addrs.isEmpty()) {
            return '';
        }
        Address__c addr = addrs[0];
        List<String> parts = new List<String>();
        if (String.isNotBlank(addr.Address_Line_1__c)) {
            parts.add(addr.Address_Line_1__c);
        }
        if (String.isNotBlank(addr.Address_Line_2__c)) {
            parts.add(addr.Address_Line_2__c);
        }
        if (String.isNotBlank(addr.Address_Line_3__c)) {
            parts.add(addr.Address_Line_3__c);
        }
        if (String.isNotBlank(addr.City__c)) {
            parts.add(addr.City__c);
        }
        if (String.isNotBlank(addr.State__c)) {
            parts.add(addr.State__c);
        }

        String line = String.join(parts, ', ');
        if (String.isNotBlank(addr.Zip_Code_Value__c )) {
            line = String.isNotBlank(line) ? line + ' - ' + addr.Zip_Code_Value__c  : addr.Zip_Code_Value__c ;
        }
        return line;
    }
}