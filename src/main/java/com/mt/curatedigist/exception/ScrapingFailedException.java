package com.mt.curatedigist.exception;

public class ScrapingFailedException extends RuntimeException{
    public ScrapingFailedException(String message) {
        super(message);
    }
}
