/**
 * @description       : Test class for EnqueueJobFlowInvocable
 * @author            : Codex
 * @group             :
 * @last modified on  : 24-04-2026
 * @last modified by  : Codex
**/
@IsTest
private class EnqueueJobFlowInvocableTest {
    @TestSetup
    static void setupData() {
        List<Opportunity> loanApplications = TestDataFactory.createLoanApplication(1);
        insert loanApplications;
    }

    @IsTest
    static void testEnqueueJob_ForInvokeTALMSAPIQueueable() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];

        EnqueueJobFlowInvocable.InputVariables inputWrapper = buildInput(
            loanApplication.Id,
            'InvokeTALMSAPIQueueable'
        );

        List<String> response = EnqueueJobFlowInvocable.enqueueJob(
            new List<EnqueueJobFlowInvocable.InputVariables>{ inputWrapper }
        );

        System.assertEquals(1, response.size(), 'Exactly one job id should be returned.');
        System.assert(String.isNotBlank(response[0]), 'Queueable job id should not be blank.');

        AsyncApexJob queuedJob = [
            SELECT Id, JobType, ApexClass.Name
            FROM AsyncApexJob
            WHERE Id = :response[0]
            LIMIT 1
        ];
        System.assertEquals('Queueable', queuedJob.JobType, 'Queued job must be of type Queueable.');
        System.assertEquals(
            'InvokeTALMSAPIQueueable',
            queuedJob.ApexClass.Name,
            'Invocable should enqueue InvokeTALMSAPIQueueable when requested.'
        );
    }

    @IsTest
    static void testEnqueueJob_ForInvokeIBTClosureAPIQueueable() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];

        EnqueueJobFlowInvocable.InputVariables inputWrapper = buildInput(
            loanApplication.Id,
            'InvokeIBTClosureAPIQueueable'
        );

        List<String> response = EnqueueJobFlowInvocable.enqueueJob(
            new List<EnqueueJobFlowInvocable.InputVariables>{ inputWrapper }
        );

        System.assertEquals(1, response.size(), 'Exactly one job id should be returned.');
        System.assert(String.isNotBlank(response[0]), 'Queueable job id should not be blank.');

        AsyncApexJob queuedJob = [
            SELECT Id, JobType, ApexClass.Name
            FROM AsyncApexJob
            WHERE Id = :response[0]
            LIMIT 1
        ];
        System.assertEquals('Queueable', queuedJob.JobType, 'Queued job must be of type Queueable.');
        System.assertEquals(
            'InvokeIBTClosureAPIQueueable',
            queuedJob.ApexClass.Name,
            'Invocable should enqueue InvokeIBTClosureAPIQueueable when requested.'
        );
    }

    @IsTest
    static void testEnqueueJob_ForUnsupportedClassName() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];

        EnqueueJobFlowInvocable.InputVariables inputWrapper = buildInput(
            loanApplication.Id,
            'UnknownQueueableClass'
        );

        List<String> response = EnqueueJobFlowInvocable.enqueueJob(
            new List<EnqueueJobFlowInvocable.InputVariables>{ inputWrapper }
        );

        System.assertEquals(1, response.size(), 'Method should always return a single-item response list.');
        System.assertEquals(
            null,
            response[0],
            'Unsupported class name should not enqueue a job and should return null id.'
        );
    }

    private static EnqueueJobFlowInvocable.InputVariables buildInput(Id loanId, String className) {
        EnqueueJobFlowInvocable.InputVariables inputWrapper = new EnqueueJobFlowInvocable.InputVariables();
        inputWrapper.loanId = loanId;
        inputWrapper.className = className;
        return inputWrapper;
    }
}