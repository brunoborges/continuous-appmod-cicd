package com.example.todo;

import jakarta.validation.ConstraintViolation;
import jakarta.validation.Validation;
import jakarta.validation.Validator;
import jakarta.validation.ValidatorFactory;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;

import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;

class TodoFormTest {

    private static ValidatorFactory validatorFactory;
    private static Validator validator;

    @BeforeAll
    static void setUpValidator() {
        validatorFactory = Validation.buildDefaultValidatorFactory();
        validator = validatorFactory.getValidator();
    }

    @AfterAll
    static void tearDownValidator() {
        validatorFactory.close();
    }

    @Test
    void trimsWhitespaceWhenTitleIsSet() {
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
    void rejectsBlankTitle() {
        TodoForm form = new TodoForm();
        form.setTitle("   ");

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isNotEmpty();
        assertThat(violations)
                .anyMatch(violation -> violation.getMessage().equals("Enter a task title."));
    }

    @Test
    void rejectsTitleLongerThan200Characters() {
        TodoForm form = new TodoForm();
        char[] longTitle = new char[201];
        java.util.Arrays.fill(longTitle, 'a');
        form.setTitle(new String(longTitle));

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isNotEmpty();
        assertThat(violations)
                .anyMatch(violation -> violation.getMessage().equals("Keep the task title to 200 characters or fewer."));
    }

    @Test
    void acceptsTitleWithExactly200Characters() {
        TodoForm form = new TodoForm();
        char[] maxTitle = new char[200];
        java.util.Arrays.fill(maxTitle, 'a');
        form.setTitle(new String(maxTitle));

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isEmpty();
    }
}
