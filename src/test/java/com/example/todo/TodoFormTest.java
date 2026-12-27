package com.example.todo;

import jakarta.validation.ConstraintViolation;
import jakarta.validation.Validation;
import jakarta.validation.Validator;
import jakarta.validation.ValidatorFactory;

import java.util.Set;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class TodoFormTest {

    private static ValidatorFactory factory;
    private static Validator validator;

    @BeforeAll
    static void setUpValidator() {
        factory = Validation.buildDefaultValidatorFactory();
        validator = factory.getValidator();
    }

    @AfterAll
    static void closeValidatorFactory() {
        factory.close();
    }

    @Test
    void trimsTitleOnSet() {
        TodoForm form = new TodoForm();
        form.setTitle("  Buy milk  ");

        assertThat(form.getTitle()).isEqualTo("Buy milk");
    }

    @Test
    void allowsNullTitleWithoutThrowing() {
        TodoForm form = new TodoForm();
        form.setTitle(null);

        assertThat(form.getTitle()).isNull();
    }

    @Test
    void rejectsBlankTitle() {
        TodoForm form = new TodoForm();
        form.setTitle("   ");

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isNotEmpty();
    }

    @Test
    void rejectsTitleLongerThan200Characters() {
        TodoForm form = new TodoForm();
        form.setTitle("a".repeat(201));

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isNotEmpty();
    }

    @Test
    void acceptsValidTitle() {
        TodoForm form = new TodoForm();
        form.setTitle("Valid task");

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isEmpty();
    }
}
