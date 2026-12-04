/**
 * @description       : Scheduler class to schedule ESignStatusUpdateBatch
 * @author            : Snehil Jaiswal
 * @created date      : 27-10-2025
 * @last modified on  : 27-10-2025
 * @last modified by  : Snehil Jaiswal
 * Test Class        : ESignStatusUpdateSchedulerTest
 * 
 * }
**/
public class ESignStatusUpdateScheduler implements Schedulable {
    
    private Integer batchSize;
    
    /**
     * @description Default constructor with default batch size of 10
     */
    public ESignStatusUpdateScheduler() {
        this.batchSize = 1;
    }
    
    /**
     * @description Constructor with custom batch size
     * @param batchSize Number of records to process in each batch
     */
    public ESignStatusUpdateScheduler(Integer batchSize) {
        this.batchSize = batchSize;
    }
    
    /**
     * @description Execute method called by the scheduler
     * @param sc SchedulableContext
     */
    public void execute(SchedulableContext sc) {
        // Execute the batch with specified batch size
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Database.executeBatch(batch, batchSize);
    }
}