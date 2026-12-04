/**
** @author        Bhavesh Sharma
** @date          08/05/2023
** @description   This class is used in DMSAddDocumentIntegrationHandler
** Test class : 
**
*/
public class DMSAddDocumentResponseWrapper {
    public NGOAddDocumentResponseBDO NGOAddDocumentResponseBDO;
    
    /**
    ** @description   This is inner class used to create JSON object
    */
    public class NGOAddDocumentResponseBDO {
        public String message;
        public String status;
        public NGOGetDocListDocDataBDO NGOGetDocListDocDataBDO;
    }
    
    /**
    ** @description   This is inner class used to create JSON object
    */
    public class NGOGetDocListDocDataBDO {
        public String accessedDateTime;
        public String author;
        public String checkOutBy;
        public String checkOutStatus;
        public String comment;
        public String createdByApp;
        public String createdByAppName;
        public String createdDateTime;
        public String docOrderNo;
        public String documentIndex;
        public String documentLock;
        public String documentName;
        public String documentSize;
        public String documentType;
        public String documentVersionNo;
        public String enableLog;
        public String expiryDateTime;
        public String filedByUser;
        public String filedDateTime;
        public String finalizedBy;
        public String ftsDocumentIndex;
        public String isIndex;
        public String location;
        public String lockByUser;
        public String loginUserRights;
        public String noOfPages;
        public String owner;
        public String ownerIndex;
        public String parentFolderIndex;
        public String referenceFlag;
        public String revisedDateTime;
        public String textISIndex;
        public String useFulInfo;
        public String versionFlag;
        public NGODataDefinitionBDO NGODataDefinitionBDO;
    }
    
    /**
    ** @description   This is inner class used to create JSON object
    */
    public class NGODataDefinitionBDO {
        public String comment;
        public String dataDefIndex;
        public String dataDefName;
        public String enableLogFlag;
        public String groupId;
        public String loginUserRights;
        public String type;
        public List<NGODataDefFieldBDO> NGODataDefFieldBDO;
    }
    
    /**
    ** @description   This is inner class used to create JSON object
    */
    public class NGODataDefFieldBDO {
        public String indexAttribute;
        public String indexFlag;
        public String indexId;
        public String indexLength;
        public String indexName;
        public String indexType;
        public String indexValue;
        public String usefulInfoFlag;
        public String usefulInfoSize;
    }
    
    /**
    * @description Method is used to deserialize JSON
    * @author Rohit Goel | 07-19-2023 
    * @param json 
    * @return DMSaddDocumentResponseWrapper 
    **/
    public static DMSaddDocumentResponseWrapper parse(String json) {
        return (DMSaddDocumentResponseWrapper) System.JSON.deserialize(json, DMSaddDocumentResponseWrapper.class);
    }
}