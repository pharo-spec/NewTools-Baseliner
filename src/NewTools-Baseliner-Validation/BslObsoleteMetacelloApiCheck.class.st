"
I report messages that Metacello keeps only for compatibility and that do nothing in a baseline (`author:`, `blessing:`, `versionString:`...), and sends of `packageRepositoryURL`, which Metacello no longer has (warning `#obsoleteMetacelloAPI`).

Only messages to the spec (the argument of the declaration methods) are reported: `self class description: ...` is another message.

See `BslCheck` for how checks are run.

"
Class {
	#name : 'BslObsoleteMetacelloApiCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'checking' }
BslObsoleteMetacelloApiCheck >> check: aValidationContext [
	"Messages to the spec that Metacello keeps only for compatibility and that do nothing (see MetacelloBaselineConstructor>>author:), and sends of packageRepositoryURL, which Metacello no longer has"

	self declarationMethodsOf: aValidationContext do: [ :methodNode :selector |
		aValidationContext addAll: (methodNode sendNodes
			 select: [ :node | (self obsoleteSelectors includes: node selector) and: [ self isSpecArgument: node receiver in: methodNode ] ]
			 thenCollect: [ :node |
				 self
					 warning: #obsoleteMetacelloAPI
					 subject: node selector asString
					 text: ('#{1} does nothing in a baseline any more: remove it' format: { node selector })
					 at: (BslSourceLocation selector: selector node: node) ]) ].
	aValidationContext document selectors do: [ :selector |
		aValidationContext addAll: ((OCParser parseMethod: (aValidationContext document sourceOf: selector)) sendNodes
			 select: [ :node | node selector = #packageRepositoryURL ]
			 thenCollect: [ :node |
				 self
					 warning: #obsoleteMetacelloAPI
					 subject: node selector asString
					 text: '#packageRepositoryURL was removed from Metacello: send packageRepositoryURLForSpec: instead'
					 at: (BslSourceLocation selector: selector node: node) ]) ]
]

{ #category : 'checking' }
BslObsoleteMetacelloApiCheck >> needsVersion [

	^ false
]

{ #category : 'checking' }
BslObsoleteMetacelloApiCheck >> obsoleteSelectors [
	"The messages MetacelloBaselineConstructor answers only with a notification that they do nothing"

	^ #( #author: #blessing: #description: #timestamp: #versionString: #configuration:with: #file: #operator: #value: #supplyingAnswers:
	     #for:version: )
]
