public class DocumentViewerHtmlController  {
    
    public string htmlContent{get;set;}
    public id documentId{get;set;} 
    
    public DocumentViewerHtmlController(ApexPages.StandardController standardController) {
         documentId = standardController.getId();
    }
    
    public void getDocument(){
        DocumentViewerController.ResultWrapper wrapper = DocumentViewerController.doCallout(documentId);
        htmlContent = (EncodingUtil.base64decode(wrapper.content)).tostring();
    }
}