"
I report the dependent projects whose GitHub or GitLab repository names its source folder (warning `#repositoryPath`): `github://owner/project:v1.0.0/src` instead of `github://owner/project:v1.0.0`. The folder is read from the repository itself (its `.project` file, which Iceberg and Metacello read), so naming it is redundant, and wrong once the repository moves its code.

For example:

```
spec baseline: 'Bloc' with: [ spec repository: 'github://pharo-graphics/Bloc:v2.0.0/src' ].
spec baseline: 'Ghost' with: [ spec repository: 'gitlab://gitlab.inria.fr:RMOD/Ghost:v1.0/repository' ].
spec baseline: 'Microdown' with: [ spec repository: 'github://pillar-markup/Microdown:v2.4.1' ]
```

I report `Bloc` (folder `src`) and `Ghost` (folder `repository`), not `Microdown`.

The fix of each finding removes the folder from that repository (`BslRemoveRepositoryPath`).

## Examples

```
BslRepositoryPathCheck exampleProblem
```

## Design Rationale

- Only GitHub and GitLab: other repositories (`bitbucket://`, `filetree://`, `gitlocal://`...) need their folder.
- A copy (`project:copyFrom:with:`) has the repository of the project it copies: each repository is reported once, under the first project loading it, and its fix changes the `repository:` of the project copied.
- A warning, not an error: the baseline loads all the same.
"
Class {
	#name : 'BslRepositoryPathCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslRepositoryPathCheck class >> demoDeclarations [

	^ 'spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:v2.0.0/src'' ].
		spec baseline: ''Ghost'' with: [ spec repository: ''gitlab://gitlab.inria.fr:RMOD/Ghost:v1.0/repository'' ].
		spec baseline: ''Microdown'' with: [ spec repository: ''github://pillar-markup/Microdown:v2.4.1'' ]'
]

{ #category : 'checking' }
BslRepositoryPathCheck >> check: aValidationContext [
	"A dependent project whose GitHub or GitLab repository names its source folder. A copy (project:copyFrom:with:) has the repository of the project it copies, which is reported once"

	| reported |
	reported := Set new.
	aValidationContext loadableSpecs select: [ :spec | spec isProjectReferenceSpec ] thenDo: [ :spec |
		spec referencedSpec repositoryDescriptions do: [ :each |
			((BslRemoveRepositoryPath pathOf: each) isNotNil and: [ (reported includes: each) not ]) ifTrue: [
				reported add: each.
				aValidationContext add: (self findingFor: each of: spec name) ] ] ]
]

{ #category : 'private' }
BslRepositoryPathCheck >> findingFor: aRepository of: aProjectName [

	^ (BslFinding
		   warningKind: #repositoryPath
		   subject: aProjectName
		   text:
			   ('The repository {1} of ''{2}'' names its source folder ''{3}'': GitHub and GitLab repositories should not, the folder is read from the repository itself'
				    format: {
					    aRepository.
					    aProjectName.
					    (BslRemoveRepositoryPath pathOf: aRepository) }))
		  addFix: (BslRemoveRepositoryPath project: aProjectName repository: aRepository);
		  yourself
]
