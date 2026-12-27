package com.example.todo;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class TodoTest {

    @Test
    void createsTodoWithGivenTitleAndNotCompletedByDefault() {
        Todo todo = new Todo("Write tests");

        assertThat(todo.getTitle()).isEqualTo("Write tests");
        assertThat(todo.isCompleted()).isFalse();
        assertThat(todo.getId()).isNull();
    }

    @Test
    void protectedNoArgConstructorIsAvailableForJpaProxying() throws Exception {
        var constructor = Todo.class.getDeclaredConstructor();
        constructor.setAccessible(true);
        Todo todo = constructor.newInstance();

        assertThat(todo.getTitle()).isNull();
        assertThat(todo.isCompleted()).isFalse();
    }
}
