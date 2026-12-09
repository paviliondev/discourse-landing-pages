import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { trustHTML } from "@ember/template";
import ValueList from "discourse/admin/components/value-list";
import CodeEditor from "discourse/components/code-editor";
import DButton from "discourse/ui-kit/d-button";
import DConditionalLoadingSpinner from "discourse/ui-kit/d-conditional-loading-spinner";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import LandingPageGlobal from "../models/landing-page-global.js";

function parseOptionalJson(value) {
  return value?.trim() ? JSON.parse(value) : null;
}

export default class GlobalAdmin extends Component {
  @tracked global;
  @tracked scripts;
  @tracked jsonHeader;
  @tracked jsonFooter;
  @tracked savingGlobal = false;
  @tracked destroyingGlobal = false;
  @tracked jsonHeaderError;
  @tracked jsonFooterError;
  @tracked resultIcon;

  constructor() {
    super(...arguments);
    this.global = this.args.global;
    this.initializeProps();
  }

  get updatingGlobal() {
    return this.destroyingGlobal || this.savingGlobal;
  }

  initializeProps() {
    this.scripts = this.global?.scripts;
    this.jsonHeader = JSON.stringify(this.global?.header || undefined, null, 4);
    this.jsonFooter = JSON.stringify(this.global?.footer || undefined, null, 4);
  }

  @action
  saveGlobal() {
    this.savingGlobal = true;
    this.jsonHeaderError = null;
    this.jsonFooterError = null;

    let header;
    try {
      header = parseOptionalJson(this.jsonHeader);
    } catch (e) {
      this.jsonHeaderError = e.message;
    }

    let footer;
    try {
      footer = parseOptionalJson(this.jsonFooter);
    } catch (e) {
      this.jsonFooterError = e.message;
    }

    if (this.jsonHeaderError || this.jsonFooterError) {
      this.savingGlobal = false;
      this.resultIcon = "xmark";
      setTimeout(() => (this.resultIcon = null), 10000);
      return;
    }

    const data = {
      global: {
        scripts: this.scripts,
        header,
        footer,
      },
    };

    LandingPageGlobal.save(data)
      .then((result) => {
        if (result.success) {
          this.resultIcon = "check";
          this.global = data.global;
        } else {
          this.resultIcon = "xmark";
        }
        setTimeout(() => (this.resultIcon = null), 10000);
      })
      .finally(() => (this.savingGlobal = false));
  }

  @action
  destroyGlobal() {
    this.destroyingGlobal = true;

    LandingPageGlobal.destroy()
      .then((result) => {
        if (result.success) {
          this.resultIcon = "check";
          this.global = {};
          this.initializeProps();
        } else {
          this.resultIcon = "xmark";
        }
        setTimeout(() => (this.resultIcon = null), 10000);
      })
      .finally(() => (this.destroyingGlobal = false));
  }

  <template>
    <div class="page-header">
      <div class="page-name">
        <span>{{i18n "admin.landing_pages.global.label"}}</span>
      </div>

      <div class="buttons">
        {{#if this.resultIcon}}
          {{dIcon this.resultIcon}}
        {{/if}}

        <DConditionalLoadingSpinner
          @condition={{this.updatingGlobal}}
          @size="small"
        />

        <DButton
          @action={{this.destroyGlobal}}
          @disabled={{this.updatingGlobal}}
          @icon="xmark"
          @label="admin.landing_pages.destroy"
        />

        <DButton
          class="btn-primary"
          @action={{this.saveGlobal}}
          @disabled={{this.updatingGlobal}}
          @icon="floppy-disk"
          @label="admin.landing_pages.save"
        />
      </div>
    </div>

    <div class="page-global">
      <div class="control-group">
        <label class="control-label">
          {{i18n "admin.landing_pages.global.scripts.label"}}
        </label>

        <ValueList @inputType="array" @values={{this.scripts}} />

        <div class="control-instructions">
          {{trustHTML (i18n "admin.landing_pages.global.scripts.description")}}
        </div>
      </div>

      <div class="control-group global-editor">
        <label class="control-label" id="landing-global-header-label">
          {{i18n "admin.landing_pages.global.header.label"}}
        </label>

        <div class="control-instructions">
          {{trustHTML (i18n "admin.landing_pages.global.header.description")}}
        </div>

        <CodeEditor
          @labelledBy="landing-global-header-label"
          @language="json"
          @lineWrapping={{true}}
          @onChange={{fn (mut this.jsonHeader)}}
          @value={{this.jsonHeader}}
        />
        {{#if this.jsonHeaderError}}
          <span class="validation-error">
            {{dIcon "xmark"}}
            {{i18n
              "admin.landing_pages.global.header.error"
              error=this.jsonHeaderError
            }}
          </span>
        {{/if}}
      </div>

      <div class="control-group global-editor">
        <label class="control-label" id="landing-global-footer-label">
          {{i18n "admin.landing_pages.global.footer.label"}}
        </label>

        <div class="control-instructions">
          {{trustHTML (i18n "admin.landing_pages.global.footer.description")}}
        </div>

        <CodeEditor
          @labelledBy="landing-global-footer-label"
          @language="json"
          @lineWrapping={{true}}
          @onChange={{fn (mut this.jsonFooter)}}
          @value={{this.jsonFooter}}
        />
        {{#if this.jsonFooterError}}
          <span class="validation-error">
            {{dIcon "xmark"}}
            {{i18n
              "admin.landing_pages.global.footer.error"
              error=this.jsonFooterError
            }}
          </span>
        {{/if}}
      </div>
    </div>
  </template>
}
