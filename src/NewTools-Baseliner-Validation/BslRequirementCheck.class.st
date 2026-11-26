"
I report a package whose code uses another package of the baseline that it does not require (error `#missingRequirement`), or requires only through a third package (warning `#indirectRequirement`).

A missing requirement means Metacello may load the package before the one it uses: classes are then missing, methods do not compile, or a subclass is created before its superclass. An indirect requirement works today, but breaks the day the package in the middle stops requiring the other one.

For example, with the code of the Baseliner, in this edited baseline:

```
spec package: 'NewTools-Baseliner-Core'.
spec package: 'NewTools-Baseliner-Core-Tests' with: [ spec requires: #( 'NewTools-Baseliner-Core' ) ].
spec package: 'NewTools-Baseliner-Validation' with: [ spec requires: #( 'NewTools-Baseliner-Core' ) ].
spec package: 'NewTools-Baseliner-Validation-Tests' with: [ spec requires: #( 'NewTools-Baseliner-Validation' ) ]
```

I report:
- `'NewTools-Baseliner-Validation-Tests' uses 'NewTools-Baseliner-Core' (BslValidationReportTest>>#testHasErrors references BslProfile, and 13 more) but requires it only through 'NewTools-Baseliner-Validation': require it directly`
- `'NewTools-Baseliner-Validation-Tests' uses 'NewTools-Baseliner-Core-Tests' (BslCheckTestCase inherits from BslBaselineTestCase) but does not require it`

The fix is to add the used package to the `requires:` of the package. The reasons (the first one, and how many more) say where the code uses it, in case the dependency is the mistake.

## Examples

```
BslRequirementCheck exampleProblem
```

See `BslCodeCheck` for the requirements and the code compared.

"
Class {
	#name : 'BslRequirementCheck',
	#superclass : 'BslCodeCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslRequirementCheck class >> demoDeclarations [

	^ 'spec package: ''NewTools-Baseliner-Core''.
		spec package: ''NewTools-Baseliner-Core-Tests'' with: [ spec requires: #( ''NewTools-Baseliner-Core'' ) ].
		spec package: ''NewTools-Baseliner-Validation'' with: [ spec requires: #( ''NewTools-Baseliner-Core'' ) ].
		spec package: ''NewTools-Baseliner-Validation-Tests'' with: [ spec requires: #( ''NewTools-Baseliner-Validation'' ) ]'
]

{ #category : 'checking' }
BslRequirementCheck >> check: aValidationContext [
	"A package whose code uses another package of the baseline that it does not require, or requires only through a third package"

	| declared |
	declared := (self packageSpecsOf: aValidationContext) collect: [ :each | each name ] as: Set.
	(self packageSpecsOf: aValidationContext) do: [ :spec |
		| direct |
		direct := self directRequirementsOf: spec in: aValidationContext.
		aValidationContext addAll: ((aValidationContext code packagesUsedBy: spec name)
			 select: [ :used | (declared includes: used) and: [ (direct includes: used) not ] ]
			 thenCollect: [ :used | self findingFor: spec using: used in: aValidationContext ]) ]
]

{ #category : 'checking' }
BslRequirementCheck >> findingFor: aPackageSpec using: aPackageName in: aValidationContext [

	| reasons through finding |
	reasons := self reasonsText: (aValidationContext code reasonsOf: aPackageSpec name on: aPackageName).
	through := (self directRequirementsOf: aPackageSpec in: aValidationContext)
		           detect: [ :each |
		           (self allRequirementsOf: (aValidationContext version packageNamed: each) in: aValidationContext) includes:
			           aPackageName ]
		           ifNone: [ nil ].
	finding := through
		           ifNil: [
			           BslFinding
				           errorKind: #missingRequirement
				           subject: aPackageSpec name
				           text: ('''{1}'' uses ''{2}'' ({3}) but does not require it' format: {
					            aPackageSpec name.
					            aPackageName.
					            reasons }) ]
		           ifNotNil: [
			           BslFinding
				           warningKind: #indirectRequirement
				           subject: aPackageSpec name
				           text: ('''{1}'' uses ''{2}'' ({3}) but requires it only through ''{4}'': require it directly' format: {
					            aPackageSpec name.
					            aPackageName.
					            reasons.
					            through }) ].
	^ finding
		  addFix: (BslAddRequirement package: aPackageSpec name requirement: aPackageName);
		  yourself
]
