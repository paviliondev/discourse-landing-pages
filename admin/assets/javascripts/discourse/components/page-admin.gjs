import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { Input } from "@ember/component";
import { fn, hash } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { dasherize } from "@ember/string";
import { trustHTML } from "@ember/template";
import CodeEditor from "discourse/components/code-editor";
import { extractError } from "discourse/lib/ajax-error";
import CategoryChooser from "discourse/select-kit/components/category-chooser";
import ComboBox from "discourse/select-kit/components/combo-box";
import GroupChooser from "discourse/select-kit/components/group-chooser";
import DButton from "discourse/ui-kit/d-button";
import DConditionalLoadingSpinner from "discourse/ui-kit/d-conditional-loading-spinner";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import LandingPage from "../models/landing-page.js";

const location = window.location;
const port = location.port ? ":" + location.port : "";
const baseUrl = location.protocol + "//" + location.hostname + port;

export default class PageAdmin extends Component {
  @tracked page;
  @tracked savingPage = false;
  @tracked destroyingPage = false;
  @tracked resultMessage;

  get pages() {
    return this.args.pages;
  }

  get themes() {
    return this.args.themes;
  }

  get groups() {
    return this.args.groups;
  }

  get menus() {
    return this.args.menus;
  }

  get updatingPage() {
    return this.destroyingPage || this.savingPage;
  }

  get hasParent() {
    return !!this.parent;
  }

  get parent() {
    return this.pages.find((page) => page.id === this.page?.parent_id) || null;
  }

  get pagePath() {
    return this.parent ? this.parent.path : this.page?.path;
  }

  get pageUrl() {
    let url = baseUrl;
    if (this.pagePath) {
      url += `/${dasherize(this.pagePath)}`;
    } else {
      url += `/${i18n("admin.landing_pages.page.path.placeholder")}`;
    }
    if (this.hasParent) {
      url += `/1`;
    }
    return url;
  }

  updateProps(props = {}) {
    this.args.updatePages(props.pages || this.pages);

    if (props.page) {
      this.page = LandingPage.create(props.page);
    } else {
      this.page = null;
    }
  }

  showErrorMessage(error) {
    this.resultMessage = {
      style: "error",
      icon: "xmark",
      text: extractError(error),
    };
    setTimeout(() => (this.resultMessage = null), 5000);
  }

  @action
  onChangePath(event) {
    const path = event.target.value;
    if (!this.page.parent_id) {
      this.page.path = path;
    }
  }

  @action
  onChangeParent(pageId) {
    this.page.parent_id = pageId;
  }

  @action
  createPage() {
    this.updateProps({ page: {} });
  }

  @action
  changePage(pageId) {
    if (pageId) {
      LandingPage.find(pageId).then((result) => this.updateProps(result));
    } else {
      this.updateProps();
    }
  }

  @action
  savePage() {
    this.savingPage = true;

    this.page
      .save()
      .then((result) => {
        if (result) {
          this.updateProps(result);
        }
      })
      .catch((error) => this.showErrorMessage(error))
      .finally(() => (this.savingPage = false));
  }

  @action
  destroyPage() {
    const hasChildren = this.pages.find(
      (page) => page.parent_id === this.page.id
    );
    if (hasChildren) {
      this.resultMessage = {
        style: "error",
        icon: "xmark",
        text: i18n("admin.landing_pages.page.destroy.has_children"),
      };
      setTimeout(() => (this.resultMessage = null), 5000);
      return;
    }

    this.destroyingPage = true;

    this.page
      .destroy()
      .then((result) => {
        if (result.success) {
          this.updateProps(result);
        }
      })
      .catch((error) => this.showErrorMessage(error))
      .finally(() => (this.destroyingPage = false));
  }

  @action
  exportPage() {
    this.page
      .export()
      .then((file) => {
        const link = document.createElement("a");
        link.href = URL.createObjectURL(file);
        link.setAttribute(
          "download",
          `discourse-${this.page.name.toLowerCase()}.zip`
        );
        link.click();
      })
      .catch((error) => this.showErrorMessage(error));
  }

  <template>
    <div class="page-controls">
      <div class="page-list-container">
        <ComboBox
          class="page-select"
          @content={{this.pages}}
          @onChange={{this.changePage}}
          @options={{hash none="admin.landing_pages.page.select"}}
          @value={{this.page.id}}
        />

        <DButton
          class="page-create"
          @action={{this.createPage}}
          @icon="plus"
          @label="admin.landing_pages.create"
        />
      </div>
    </div>

    {{#if this.page}}
      <div class="page-header">
        <div class="page-name">
          <span>
            {{#if this.page.name}}
              {{this.page.name}}
            {{else}}
              {{i18n "admin.landing_pages.page.name.label"}}
            {{/if}}
          </span>
        </div>

        <div class="buttons">
          {{#if this.resultMessage}}
            <span class={{this.resultMessage.style}}>
              {{dIcon this.resultMessage.icon}}
              {{trustHTML this.resultMessage.text}}
            </span>
          {{/if}}

          <DConditionalLoadingSpinner
            @condition={{this.updatingPage}}
            @size="small"
          />

          {{#if this.page.id}}
            <DButton
              @action={{this.exportPage}}
              @disabled={{this.updatingPage}}
              @href={{this.page.exportUrl}}
              @icon="upload"
              @label="admin.landing_pages.page.export"
            />

            <DButton
              @action={{this.destroyPage}}
              @disabled={{this.updatingPage}}
              @icon="xmark"
              @label="admin.landing_pages.destroy"
            />
          {{/if}}

          <DButton
            class="btn-primary"
            @action={{this.savePage}}
            @disabled={{this.updatingPage}}
            @icon="floppy-disk"
            @label="admin.landing_pages.save"
          />
        </div>

        <div class="page-url">
          <a href={{this.pageUrl}} rel="noopener noreferrer" target="_blank">
            {{this.pageUrl}}
            {{dIcon "up-right-from-square"}}
          </a>
        </div>
      </div>

      <div class="page-details">
        <div class="control-group">
          <label class="control-label">
            {{i18n "admin.landing_pages.page.name.label"}}
          </label>

          <Input class="page-name" @value={{this.page.name}} />

          <div class="control-instructions">
            {{i18n "admin.landing_pages.page.name.instructions"}}
          </div>
        </div>

        <div class="control-group">
          <label class="control-label">
            {{i18n "admin.landing_pages.page.path.label"}}
          </label>

          <Input
            class="page-path"
            disabled={{this.hasParent}}
            @value={{readonly this.pagePath}}
            {{on "input" this.onChangePath}}
          />

          <div class="control-instructions">
            {{i18n "admin.landing_pages.page.path.instructions"}}
          </div>
        </div>

        <div class="control-group">
          <label class="control-label">
            {{i18n "admin.landing_pages.page.parent.label"}}
          </label>

          <ComboBox
            class="page-select page-parent"
            @content={{this.pages}}
            @onChange={{this.onChangeParent}}
            @options={{hash none="admin.landing_pages.page.select"}}
            @value={{this.page.parent_id}}
          />

          <div class="control-instructions">
            {{i18n "admin.landing_pages.page.parent.instructions"}}
          </div>
        </div>

        <div class="control-group">
          <label class="control-label">
            {{i18n "admin.landing_pages.page.menu.label"}}
          </label>

          <ComboBox
            class="menu-select"
            @content={{this.menus}}
            @nameProperty="name"
            @onChange={{fn (mut this.page.menu)}}
            @options={{hash none="admin.landing_pages.page.menu.select"}}
            @value={{this.page.menu}}
            @valueProperty="name"
          />

          <div class="control-instructions">
            {{i18n "admin.landing_pages.page.menu.instructions"}}
          </div>
        </div>
      </div>

      <div class="page-assets">
        <div class="control-group">
          <label class="control-label">
            {{i18n "admin.landing_pages.page.theme.label"}}
          </label>

          <ComboBox
            @class="theme-select"
            @content={{this.themes}}
            @onChange={{fn (mut this.page.theme_id)}}
            @options={{hash none="admin.landing_pages.page.theme.select"}}
            @value={{this.page.theme_id}}
          />

          <div class="control-instructions">
            {{i18n "admin.landing_pages.page.theme.instructions"}}
          </div>
        </div>

        <div class="control-group">
          <label class="control-label">
            {{i18n "admin.landing_pages.page.groups.label"}}
          </label>

          <GroupChooser
            @class="group-select"
            @content={{this.groups}}
            @labelProperty="name"
            @onChange={{fn (mut this.page.group_ids)}}
            @value={{this.page.group_ids}}
          />

          <div class="control-instructions">
            {{i18n "admin.landing_pages.page.groups.instructions"}}
          </div>
        </div>

        <div class="control-group">
          <label class="control-label">
            {{i18n "admin.landing_pages.page.category.label"}}
          </label>

          <CategoryChooser
            @class="category-select"
            @onChange={{fn (mut this.page.category_id)}}
            @options={{hash
              clearable=true
              disabled=this.hasParent
              none="admin.landing_pages.page.category.select"
            }}
            @value={{this.page.category_id}}
          />

          <div class="control-instructions">
            {{i18n "admin.landing_pages.page.category.instructions"}}
          </div>
        </div>
      </div>

      <div class="page-editor">
        <label class="control-label" id="landing-page-body-label">
          {{i18n "admin.landing_pages.page.body.label"}}
        </label>

        <div class="control-instructions">
          {{i18n "admin.landing_pages.page.body.instructions"}}
        </div>

        <CodeEditor
          @labelledBy="landing-page-body-label"
          @language="html"
          @onChange={{fn (mut this.page.body)}}
          @value={{this.page.body}}
        />
      </div>
    {{/if}}
  </template>
}
