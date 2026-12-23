package com.example.todo;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class TodoFormTest {

    @Test
    void trimsLeadingAndTrailingWhitespaceWhenSettingTitle() {
        TodoForm form = new TodoForm();
        form.setTitle("  Buy milk  ");
        assertThat(form.getTitle()).isEqualTo("Buy milk");
    }

    @Test
    void keepsNullTitleAsNull() {
        TodoForm form = new TodoForm();
        form.setTitle(null);
        assertThat(form.getTitle()).isNull();
    }

    @Test
    void defaultTitleIsNullBeforeAnyValueIsSet() {
        TodoForm form = new TodoForm();
        assertThat(form.getTitle()).isNull();
    }

    @Test
    void preservesSingleWordTitleWithoutWhitespace() {
        TodoForm form = new TodoForm();
        form.setTitle("Task");
        assertThat(form.getTitle()).isEqualTo("Task");
    }
}
