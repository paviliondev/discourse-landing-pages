import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import DModalCancel from "discourse/ui-kit/d-modal-cancel";
import { i18n } from "discourse-i18n";
import LandingPage from "../../models/landing-page.js";

export default class ImportPages extends Component {
  @service dialog;

  @tracked pageFile;
  @tracked loading = false;

  get importDisabled() {
    return !this.pageFile || this.loading;
  }

  @action
  uploadFile(event) {
    this.pageFile = event.target.files[0];
  }

  @action
  importPage() {
    const data = new FormData();
    data.append("page", this.pageFile);

    this.loading = true;
    LandingPage.import(data)
      .then((result) => {
        this.args.closeModal(result);
      })
      .catch((e) => {
        if (typeof e === "string") {
          this.dialog.alert(e);
        } else {
          popupAjaxError(e);
        }
      })
      .finally(() => (this.loading = false));
  }

  <template>
    <DModal
      class="upload-selector import-pages"
      @closeModal={{@closeModal}}
      @title={{i18n "admin.landing_pages.import.title"}}
    >
      <:body>
        <div class="inputs">
          <input
            accept=".zip,application/zip"
            id="file-input"
            type="file"
            {{on "change" this.uploadFile}}
          /><br />
          <span class="description">{{i18n
              "admin.landing_pages.import.file_tip"
            }}</span>
        </div>
      </:body>

      <:footer>
        <DButton
          class="btn btn-primary"
          @action={{this.importPage}}
          @disabled={{this.importDisabled}}
          @label="admin.landing_pages.import.button"
        />
        <DModalCancel @close={{@closeModal}} />
      </:footer>
    </DModal>
  </template>
}
