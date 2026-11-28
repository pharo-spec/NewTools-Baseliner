Extension { #name : 'IceSemanticVersion' }

{ #category : '*NewTools-Baseliner-Release' }
IceSemanticVersion class >> fromString: aString [
	"The version aString writes strictly as MAJOR.MINOR.PATCH (decimal numbers in ASCII digits, without leading zeros), nil for anything else"

	| numbers |
	numbers := (aString splitOn: $.) asArray.
	numbers size = 3 ifFalse: [ ^ nil ].
	(numbers allSatisfy: [ :each | self isVersionNumberString: each ]) ifFalse: [ ^ nil ].
	^ self fromArray: (numbers collect: [ :each | each asNumber ])
]

{ #category : '*NewTools-Baseliner-Release' }
IceSemanticVersion class >> isVersionNumberString: aString [
	"Whether aString writes a number of a version: ASCII digits, and no leading zero"

	aString ifEmpty: [ ^ false ].
	(aString allSatisfy: [ :each | each between: $0 and: $9 ]) ifFalse: [ ^ false ].
	^ aString size = 1 or: [ aString first ~= $0 ]
]
