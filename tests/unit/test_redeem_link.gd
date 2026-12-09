extends TestCase


func test_reads_the_code_from_the_link_fragment() -> void:
	assert_eq(RedeemLink.code_from_fragment("#code=ABCD-EFGH-JKMN"), "ABCD-EFGH-JKMN")
	assert_eq(RedeemLink.code_from_fragment("#foo=1&code=abcd%20efgh"), "abcd efgh")


func test_ignores_fragments_without_a_code() -> void:
	assert_eq(RedeemLink.code_from_fragment(""), "")
	assert_eq(RedeemLink.code_from_fragment("#code="), "")
	assert_eq(RedeemLink.code_from_fragment("#coupon=ABCD"), "")
