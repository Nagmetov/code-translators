def sum_numbers(a, b):
    return a + b

x = 1
total = 0

while x == 1:
    if total == 0:
        print("Starting calculation")
        total = sum_numbers(10, 20)
    
    print(total)
    x = 0

print("Done")
