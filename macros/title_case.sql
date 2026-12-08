{% macro title_case(col) %}
    array_to_string(
        list_transform(
            string_split(lower({{ col }}), ' '),
            lambda word: array_to_string(
                list_transform(
                    string_split(word, '-'),
                    lambda part: case when length(part) > 0
                                 then upper(left(part, 1)) || substr(part, 2)
                                 else part end
                ),
                '-'
            )
        ),
        ' '
    )
{% endmacro %}
