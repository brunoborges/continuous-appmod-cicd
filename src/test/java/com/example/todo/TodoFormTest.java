package com.example.todo;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class TodoFormTest {

    @Test
    void trimsTitleWhenSet() {
        TodoForm form = new TodoForm();
        form.setTitle("  Buy milk  ");
        assertThat(form.getTitle()).isEqualTo("Buy milk");
    }

    @Test
    void preservesNullTitle() {
        TodoForm form = new TodoForm();
        form.setTitle(null);
        assertThat(form.getTitle()).isNull();
    }

    @Test
    void defaultTitleIsNull() {
        TodoForm form = new TodoForm();
        assertThat(form.getTitle()).isNull();
    }
}
