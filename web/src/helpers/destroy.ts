/** How many items of a stack "Destroy" takes: the amount field, the whole stack when it is 0 or above (#708). */
export const destroyCount = (stack: number, amount: number) => (amount > 0 && amount < stack ? amount : stack);
