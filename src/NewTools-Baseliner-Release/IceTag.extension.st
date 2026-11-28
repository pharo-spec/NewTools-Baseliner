Extension { #name : 'IceTag' }

{ #category : '*NewTools-Baseliner-Release' }
IceTag >> isVersionTag [

	^ self semanticVersion isNotNil
]

{ #category : '*NewTools-Baseliner-Release' }
IceTag >> semanticVersion [
	"The version I name when my name is strictly vMAJOR.MINOR.PATCH (v1.5.0), nil for any other name"

	(name isNotNil and: [ name beginsWith: 'v' ]) ifFalse: [ ^ nil ].
	^ IceSemanticVersion fromString: name allButFirst
]
