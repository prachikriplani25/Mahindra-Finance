public without sharing class ContentDocumentPurgeBatch implements Database.Batchable<SObject> {
    private final String whereClause;

    /**
     * @param whereClause SOQL WHERE clause applied to ContentDocumentLink (e.g., "LinkedEntityId IN :ids")
     */
    public ContentDocumentPurgeBatch(String whereClause) {
        this.whereClause = String.isNotBlank(whereClause) ? whereClause.trim() : null;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        String base = 'SELECT ContentDocumentId FROM ContentDocumentLink';
        if (String.isNotBlank(whereClause)) {
            base += ' WHERE ' + whereClause;
        }
        return Database.getQueryLocator(base);
    }

    public void execute(Database.BatchableContext bc, List<ContentDocumentLink> scope) {
        if (scope == null || scope.isEmpty()) {
            return;
        }
        Set<Id> docIds = new Set<Id>();
        for (ContentDocumentLink link : scope) {
            docIds.add(link.ContentDocumentId);
        }
        if (!docIds.isEmpty() && !Test.isRunningtest()) {
            // First delete links, then documents
            Database.delete(scope, false);
            Database.delete(new List<ContentDocument>([SELECT Id FROM ContentDocument WHERE Id IN :docIds]), false);
        }
    }

    public void finish(Database.BatchableContext bc) {
        // No-op; hook available for logging/notifications if needed
    }


}