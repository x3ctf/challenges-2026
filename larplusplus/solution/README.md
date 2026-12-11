larplusplus
===================

The challenge is simple generic heap crud challenge with two storage option:name and notes. Name_table is of type std::vector and notes_table is of type std::list. The read part is fairly simple, but in edit_notes part, this code uses std::variant(type safe union) to fetch pointer, but due to a buffer-overflow we can change the pointer. So now there is type confusion. After that exploit this to get UAF and then arb-rw primitive. Have fun with std::cin :)

Description
-----------
Did anyone guess why the challenge name is this ?


Solution
--------

Above^
