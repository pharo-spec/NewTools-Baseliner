"
I report a package the baseline declares under the profile of this image but that is not in the repository of the baseline (error `#missingPackage`): misspelled, renamed, or never committed. Metacello fails to load it.

A package that is in the repository but not loaded, or whose repository is unknown, is an info (`#unloadedPackage`): it is often the tests, when only the default group was loaded, and the other level 2 checks skip it. When no package of the baseline is loaded, one info says so, and only the packages missing from the repository are reported.

For example, in this edited baseline of the Baseliner, whose repository has no package `NewTools-Baseliner-Transformation`:

```
spec package: 'NewTools-Baseliner-Core'.
spec package: 'NewTools-Baseliner-Transformation' with: [ spec requires: #( 'NewTools-Baseliner-Core' ) ]
```

I report `The package 'NewTools-Baseliner-Transformation' is declared but is not in the repository`.

The fix is to correct the name of the package, or to commit the package.

## Examples

```
BslMissingPackageCheck exampleProblem
```

See `BslCodeCheck` for when I run. The repository is the one of the origin of the document (`BslOrigin>>repositoryPackageNames`).

"
Class {
	#name : 'BslMissingPackageCheck',
	#superclass : 'BslCodeCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslMissingPackageCheck class >> demoDeclarations [

	^ 'spec package: ''NewTools-Baseliner-Core''.
		spec package: ''NewTools-Baseliner-Transformation'' with: [ spec requires: #( ''NewTools-Baseliner-Core'' ) ]'
]

{ #category : 'checking' }
BslMissingPackageCheck >> check: aValidationContext [
	"A package the baseline declares under the profile but that is not in the repository: misspelled, renamed, or never committed, Metacello fails to load it. A package that is only not loaded is reported as an info: the other checks of the code skip it. When no package is loaded, one info says so"

	| packages unloaded inRepository findings |
	packages := aValidationContext loadableSpecs select: [ :spec | spec isPackageSpec ].
	unloaded := packages reject: [ :spec | aValidationContext code includesPackage: spec name ].
	inRepository := aValidationContext document origin repositoryPackageNames.
	findings := unloaded collect: [ :spec | self findingForUnloaded: spec name in: inRepository ].
	(packages isNotEmpty and: [ unloaded size = packages size ]) ifTrue: [
		aValidationContext add: (BslFinding
			 infoKind: #unloadedPackage
			 subject: aValidationContext document baselineClassName
			 text: 'No package of the baseline is loaded: its code is not checked').
		findings := findings select: [ :each | each isError ] ].
	aValidationContext addAll: findings
]

{ #category : 'private' }
BslMissingPackageCheck >> findingForUnloaded: aPackageName in: aCollectionOfNamesOrNil [

	(aCollectionOfNamesOrNil isNotNil and: [ (aCollectionOfNamesOrNil includes: aPackageName) not ]) ifTrue: [
		^ (BslFinding
			   errorKind: #missingPackage
			   subject: aPackageName
			   text: ('The package ''{1}'' is declared but is not in the repository' format: { aPackageName }))
			  addFix: (BslRemovePackage name: aPackageName);
			  yourself ].
	^ BslFinding
		  infoKind: #unloadedPackage
		  subject: aPackageName
		  text: ('The package ''{1}'' is not loaded: its code is not checked' format: { aPackageName })
]
