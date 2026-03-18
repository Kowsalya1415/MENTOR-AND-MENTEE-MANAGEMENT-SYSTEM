import { LightningElement, wire } from 'lwc';
import getMentees from '@salesforce/apex/MentorMenteeController.getMentees';
import { NavigationMixin } from 'lightning/navigation';

export default class MentorDashboard extends NavigationMixin(LightningElement) {

    columns = [
        { label: 'Name', fieldName: 'Name' },
        { label: 'Email', fieldName: 'Email__c' },
        { label: 'Department', fieldName: 'Department__c' },
        {
            type: 'button',
            typeAttributes: {
                label: 'View Details',
                name: 'view'
            }
        }
    ];

    @wire(getMentees)
    mentees;

    handleRowAction(event) {
        const menteeId = event.detail.row.Id;
        
        this[NavigationMixin.Navigate]({
            type: 'standard__component',
            attributes: {
                componentName: 'c__menteeDetails'
            },
            state: {
                c__recordId: menteeId
            }
        });
    }
}