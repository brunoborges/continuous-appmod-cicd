package com.example.todo;

import java.util.Set;

import jakarta.validation.ConstraintViolation;
import jakarta.validation.Validation;
import jakarta.validation.Validator;
import jakarta.validation.ValidatorFactory;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Verifies that the Jakarta Bean Validation annotations on {@link TodoForm}
 * (migrated from javax.validation as part of the Spring Boot 4 / Jakarta EE
 * upgrade) are still wired up correctly.
 */
class TodoFormValidationTest {

    private static ValidatorFactory validatorFactory;
    private static Validator validator;

    @BeforeAll
    static void setUpValidator() {
        validatorFactory = Validation.buildDefaultValidatorFactory();
        validator = validatorFactory.getValidator();
    }

    @AfterAll
    static void closeValidator() {
        validatorFactory.close();
    }

    @Test
    void blankTitleFailsNotBlankConstraint() {
        TodoForm form = new TodoForm();
        form.setTitle("   ");

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isNotEmpty();
        assertThat(violations)
                .extracting(ConstraintViolation::getMessage)
                .contains("Enter a task title.");
    }

    @Test
    void tooLongTitleFailsSizeConstraint() {
        TodoForm form = new TodoForm();
        form.setTitle("a".repeat(201));

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations)
                .extracting(ConstraintViolation::getMessage)
                .contains("Keep the task title to 200 characters or fewer.");
    }

    @Test
    void validTitlePassesAllConstraints() {
        TodoForm form = new TodoForm();
        form.setTitle("Buy milk");

        Set<ConstraintViolation<TodoForm>> violations = validator.validate(form);

        assertThat(violations).isEmpty();
    }
}
