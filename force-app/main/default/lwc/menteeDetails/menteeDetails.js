import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getMenteeDetails from '@salesforce/apex/MentorMenteeController.getMenteeDetails';

export default class MenteeDetails extends LightningElement {

    @api recordId;
    mentee;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference && currentPageReference.state) {
            this.recordId = currentPageReference.state.c__recordId;
        }
    }

    @wire(getMenteeDetails, { menteeId: '$recordId' })
    wiredMentee({ error, data }) {
        if (data) {
            this.mentee = data;
        } else if (error) {
            console.error(error);
        }
    }
}