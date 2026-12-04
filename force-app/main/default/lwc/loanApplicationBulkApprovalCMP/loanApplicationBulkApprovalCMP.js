import { LightningElement, wire, track } from 'lwc';
import getApplicationApprovalDetails from '@salesforce/apex/BulkApprovalController.getApplicationApprovalDetails';
import approveLoanApplication from '@salesforce/apex/BulkApprovalController.approveLoanApplication';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const PAGE_SIZE = 10;
const MAX_SELECTION = 10;

export default class LoanApplicationBulkApprovalCMP extends LightningElement {
    @track allApplications = [];   // master List
    @track applicationDetails = []; // wrapper list
    @track paginatedApplications = [];
    @track selectedIds = new Set();
    @track commentsMap = new Map();
    @track currentPage = 1;
    @track selectedApprovalType =  'All';  // selected value
    @track showSpinner = false;
    @track filteredApplications = [];
    error;

    sortOptions = [
    { label: 'All', value: 'All' },
    { label: 'Re-approval', value: 'Re-approval' },
    { label: 'Fresh', value: 'Fresh' },
    
    ];
    // Fetch wrapper data { label: 'RCU Refer', value: 'RCU Refer' }
    @wire(getApplicationApprovalDetails)
    wiredApplications({ data, error }) {
        if (data) {
            console.log('Wrapper Data:', data);
            this.applicationDetails = data.map(app => ({
                ...app,
                comment: '',
                isSelected: false
            }));
            this.allApplications = this.applicationDetails;
            // ✅ initialize filtered list same as all
            this.applyFilter();
        } else if (error) {
            this.error = error;
            console.error(error);
        }
    }

    // Handle dropdown change
    handleSortChange(event) {
        this.selectedApprovalType = event.detail.value;
        console.log('Selected approval type:', this.selectedApprovalType);
        this.currentPage = 1;
        this.applyFilter();
         console.log('Finlter1',this.selectedApprovalType);
    }

    // ✅ Apply filtering logic based on selection
    applyFilter() {
         this.applicationDetails = this.allApplications;
        console.log('Finlter',this.selectedApprovalType);
        if (this.selectedApprovalType === 'Re-approval') {
            this.filteredApplications = this.applicationDetails.filter(app => app.isReApproval === true);
        } else if (this.selectedApprovalType === 'Fresh') {
            this.filteredApplications = this.applicationDetails.filter(app => app.isReApproval === false);
        } else {
            this.filteredApplications = [...this.applicationDetails];
        }
        console.log(this.filteredApplications);
        this.applicationDetails = this.filteredApplications
        this.setPaginatedData();
    }

    // Pagination
    get totalPages() {
        return Math.ceil(this.applicationDetails.length / PAGE_SIZE);
    }

    get isFirstPage() {
        return this.currentPage === 1;
    }

    get isLastPage() {
        return this.currentPage === this.totalPages;
    }

    handleNext() {
        if (!this.isLastPage) {
            this.currentPage++;
            this.setPaginatedData();
        }
    }

    handlePrev() {
        if (!this.isFirstPage) {
            this.currentPage--;
            this.setPaginatedData();
        }
    }

    setPaginatedData() {
        const start = (this.currentPage - 1) * PAGE_SIZE;
        const end = start + PAGE_SIZE;
        this.paginatedApplications = this.applicationDetails.slice(start, end);
    }

    // Selection
    get isBulkDisabled() {
        return this.selectedIds.size === 0;
    }

    handleRowSelect(event) {
        const id = event.target.dataset.id;
        const checked = event.target.checked;
        const app = this.applicationDetails.find(o => o.loanApplicationId === id);
        if (app) app.isSelected = checked;

        const newSet = new Set(this.selectedIds);
        if (checked) {
            if (newSet.size >= MAX_SELECTION) {
                this.showToast(
                    'Error',
                    `You can select only up to ${MAX_SELECTION} applications at a time.`,
                    'error'
                );
                event.target.checked = false;
                app.isSelected = false;
                return;
            }
            newSet.add(id);
        } else {
            newSet.delete(id);
        }
        this.selectedIds = newSet;
    }

    // Comment tracking
    handleCommentChange(event) {
        const id = event.target.dataset.id;
        const value = event.target.value.trim();
        const app = this.applicationDetails.find(o => o.loanApplicationId === id);
        if (app) app.comment = value;
        this.commentsMap.set(id, value);
    }

    // Bulk approval logic
    async handleBulkApprove() {
        this.showSpinner = true;
        const ids = Array.from(this.selectedIds);
        if (ids.length === 0) {
            this.showToast('Error', 'Please select at least one application.', 'error');
            return;
        }

        const successfullyApproved = [];

        for (const id of ids) {
             const appName = this.getAppNameById(id);
            const comment = this.commentsMap.get(id) || '';
            if (comment.length < 20 || comment.length > 2000) {
                this.showToast(
                    'Error',
                    `Application ${appName || id} must have a valid comment (20–2000 chars).`,
                    'error'
                );
                continue;
            }

            try {
                const result = await approveLoanApplication({ opportunityId: id, comment });

                if (result && result.success) {
                    this.showToast('Success', `Application ${appName || id} approved successfully.`, 'success');
                    this.showSpinner = false;
                    successfullyApproved.push(id);
                } else {
                    this.showToast(
                        'Error',
                        result?.message || `Failed to approve ${appName || id}.`,
                        'error'
                    );
                    hasError = true;
                    this.showSpinner = false;
                }
            } catch (error) {
                this.showToast(
                    'Error',
                    `Failed to approve ${appName || id}: ${error.body?.message || 'Unknown error'}`,
                    'error'
                );
                this.showSpinner = false;
            }
        }       

        // ✅ Remove approved applications from all lists (no reload)
        if (successfullyApproved.length > 0) {
            this.allApplications = this.allApplications.filter(app => !successfullyApproved.includes(app.loanApplicationId));
            this.applicationDetails = this.applicationDetails.filter(app => !successfullyApproved.includes(app.loanApplicationId));
            this.filteredApplications = this.filteredApplications.filter(app => !successfullyApproved.includes(app.loanApplicationId));
            this.paginatedApplications = this.paginatedApplications.filter(app => !successfullyApproved.includes(app.loanApplicationId));

            // Remove from selected IDs
            successfullyApproved.forEach(id => this.selectedIds.delete(id));

            // Rebuild pagination for clean UI
            this.setPaginatedData();
        }

        this.showSpinner = false;
        
    }

    getAppNameById(id) {
    const app = this.applicationDetails.find(a => a.loanApplicationId === id);
    return app ? app.loanApplication?.Application_Id__c : '';
}

    // Utility
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    refreshList() {
        this.showSpinner = true;
        getApplicationApprovalDetails().then(result => {
            this.applicationDetails = result.map(app => ({
                ...app,
                comment: '',
                isSelected: false
            }));
            this.selectedIds = new Set();
            this.currentPage = 1;
            this.setPaginatedData();
        });
        this.showSpinner = false;
    }

    get errorMessage() {
        return this.error?.body?.message || 'An unexpected error occurred.';
    }

    // ✅ New: Getter to pass to template easily
    get hasApplications() {
        return this.paginatedApplications && this.paginatedApplications.length > 0;
    }

    // ✅ Optional: Ensure the child component doesn’t overflow parent layout
    renderedCallback() {
        const children = this.template.querySelectorAll('c-loan-application-bulk-approval-child');
        children.forEach(child => {
            child.style.maxWidth = '100%';
            child.style.overflowX = 'auto';
        });
    }
}